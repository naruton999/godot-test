#!/usr/bin/env perl
# Generates the original chiptune soundtrack and sound effects for STARSWEEP.
# Usage: perl tools/gen_audio.pl
# Output: assets/audio/*.wav (22050 Hz, 16-bit, mono)
use strict;
use warnings;
use FindBin;
use POSIX qw(floor);

my $SR = 22050;
my $TAU = 6.283185307179586;
my $OUT = "$FindBin::Bin/../assets/audio";
mkdir "$FindBin::Bin/../assets" unless -d "$FindBin::Bin/../assets";
mkdir $OUT unless -d $OUT;

srand(20261203);

my @bass_pattern = (0, 0, 7, 0, 0, 7, 0, 0);
my @arp_pattern  = (0, 1, 2, 3, 2, 1, 2, 3);

sub midi_freq {
	my ($n) = @_;
	return 440.0 * (2.0 ** (($n - 69) / 12.0));
}

sub clamp16 {
	my ($v) = @_;
	$v *= 32767.0;
	return 32767 if $v > 32767;
	return -32768 if $v < -32768;
	return int($v);
}

sub write_wav {
	my ($file, $buf) = @_;
	my $n = scalar @$buf;
	my $data = pack('s<*', map { clamp16($_) } @$buf);
	my $hdr = 'RIFF' . pack('V', 36 + length($data)) . 'WAVE'
		. 'fmt ' . pack('V', 16) . pack('v', 1) . pack('v', 1)
		. pack('V', $SR) . pack('V', $SR * 2) . pack('v', 2) . pack('v', 16)
		. 'data' . pack('V', length($data));
	open(my $fh, '>:raw', $file) or die "$file: $!";
	print $fh $hdr, $data;
	close $fh;
	printf "%-42s %6.2fs\n", $file, $n / $SR;
}

sub add_note {
	my ($buf, $start, $dur, $freq, $amp, $wave, $decay, $duty) = @_;
	$duty = 0.5 unless defined $duty;
	$decay = 0.0 unless defined $decay;
	my $n = int($dur * $SR);
	return if $n <= 0;
	my $start_i = int($start * $SR);
	my $phase = 0.0;
	my $step = $freq / $SR;
	my $attack = int(0.004 * $SR) + 1;
	my $release = int(0.018 * $SR) + 1;
	for my $i (0 .. $n - 1) {
		my $idx = $start_i + $i;
		next if $idx < 0 || $idx > $#$buf;
		my $env = 1.0;
		$env = $i / $attack if $i < $attack;
		$env *= ($n - $i) / $release if $i > $n - $release;
		$env *= exp(-$decay * $i / $SR);
		my $s = 0.0;
		my $p = $phase - floor($phase);
		if ($wave eq 'square') {
			$s = $p < $duty ? 1.0 : -1.0;
		} elsif ($wave eq 'tri') {
			$s = 4.0 * abs($p - 0.5) - 1.0;
		} elsif ($wave eq 'saw') {
			$s = 2.0 * $p - 1.0;
		} elsif ($wave eq 'noise') {
			$s = rand() * 2.0 - 1.0;
		}
		$buf->[$idx] = ($buf->[$idx] // 0.0) + $s * $env * $amp;
		$phase += $step;
	}
}

sub add_sweep {
	my ($buf, $start, $dur, $f0, $f1, $amp, $decay) = @_;
	my $n = int($dur * $SR);
	my $start_i = int($start * $SR);
	my $phase = 0.0;
	$decay = 6.0 unless defined $decay;
	for my $i (0 .. $n - 1) {
		my $idx = $start_i + $i;
		next if $idx < 0 || $idx > $#$buf;
		my $t = $i / $n;
		my $f = $f0 + ($f1 - $f0) * $t;
		my $env = exp(-$decay * $t) * (1.0 - $t) ** 2;
		$buf->[$idx] = ($buf->[$idx] // 0.0) + sin($phase * $TAU) * $env * $amp;
		$phase += $f / $SR;
	}
}

sub add_noise {
	my ($buf, $start, $dur, $amp, $decay) = @_;
	my $n = int($dur * $SR);
	my $start_i = int($start * $SR);
	$decay = 12.0 unless defined $decay;
	for my $i (0 .. $n - 1) {
		my $idx = $start_i + $i;
		next if $idx < 0 || $idx > $#$buf;
		my $env = exp(-$decay * $i / $n) * (1.0 - $i / $n);
		$buf->[$idx] = ($buf->[$idx] // 0.0) + (rand() * 2.0 - 1.0) * $env * $amp;
	}
}

sub add_kick {
	my ($buf, $start, $amp) = @_;
	add_sweep($buf, $start, 0.17, 150.0, 45.0, $amp, 5.0);
}

sub add_snare {
	my ($buf, $start, $amp) = @_;
	add_noise($buf, $start, 0.11, $amp, 9.0);
	add_note($buf, $start, 0.06, 185.0, $amp * 0.5, 'square', 18.0, 0.5);
}

sub add_hat {
	my ($buf, $start, $amp) = @_;
	add_noise($buf, $start, 0.03, $amp, 30.0);
}

sub normalize {
	my ($buf, $peak) = @_;
	my $max = 0.0;
	for my $v (@$buf) {
		next unless defined $v;
		my $a = abs($v);
		$max = $a if $a > $max;
	}
	return if $max <= 0.0;
	my $scale = $peak / $max;
	for my $i (0 .. $#$buf) {
		$buf->[$i] = ($buf->[$i] // 0.0) * $scale;
	}
}

sub compose {
	my (%o) = @_;
	my $beat = 60.0 / $o{bpm};
	my $bars = $o{bars};
	my $N = int($bars * 4 * $beat * $SR);
	my @main;
	$#main = $N - 1;
	my @lead;
	$#lead = $N - 1;

	for my $bar (0 .. $bars - 1) {
		my $bar_t = $bar * 4 * $beat;
		my $chord = $o{chords}[ int($bar / 2) % scalar(@{ $o{chords} }) ];
		my ($root, $quality) = @$chord;
		my @tones = $quality eq 'm' ? (0, 3, 7, 12) : (0, 4, 7, 12);

		for my $i (0 .. 7) {
			my $off = $bass_pattern[$i];
			add_note(\@main, $bar_t + $i * 0.5 * $beat, 0.42 * $beat, midi_freq($root + $off), $o{bass_amp} // 0.15, 'square', 2.0, 0.5);
		}

		my $step = $o{arp_8th} ? 0.5 : 0.25;
		my $count = int(4 / $step);
		for my $i (0 .. $count - 1) {
			my $tone = $tones[$arp_pattern[$i % 8]];
			my $oct = ($i % 8 >= 4 and !$o{arp_low}) ? 12 : 0;
			add_note(\@main, $bar_t + $i * $step * $beat, $step * $beat * 0.86, midi_freq($root + 12 + $tone + $oct), $o{arp_amp} // 0.05, 'tri', 3.0);
		}

		if ($o{pad}) {
			for my $ti (0 .. 2) {
				add_note(\@main, $bar_t, 4 * $beat * 0.95, midi_freq($root + 12 + $tones[$ti]), 0.011, 'tri', 0.2);
			}
		}

		my $drums = $o{drums} // 1;
		if ($drums > 0) {
			add_kick(\@main, $bar_t, 0.42);
			add_kick(\@main, $bar_t + 2 * $beat, 0.36);
			add_snare(\@main, $bar_t + 1 * $beat, 0.16);
			add_snare(\@main, $bar_t + 3 * $beat, 0.16);
			if ($drums >= 2) {
				add_kick(\@main, $bar_t + 2.5 * $beat, 0.28);
				add_snare(\@main, $bar_t + 3.5 * $beat, 0.10);
			}
			for my $h (0 .. 7) {
				add_hat(\@main, $bar_t + $h * 0.5 * $beat, $h % 2 == 0 ? 0.035 : 0.02);
			}
		}
	}

	my $pos = 0.0;
	for my $note (@{ $o{melody} }) {
		my ($m, $len) = @$note;
		if ($m > 0) {
			add_note(\@lead, $pos * $beat, $len * $beat * 0.92, midi_freq($m), $o{lead_amp} // 0.09, $o{lead_wave} // 'square', 0.9, 0.25);
		}
		$pos += $len;
	}
	warn "melody length mismatch for $o{name}: $pos vs " . ($bars * 4) . " beats\n"
		if abs($pos - $bars * 4) > 0.001;

	my $echo = $o{echo} // 0.0;
	my $d1 = int($beat * 0.75 * $SR);
	my $d2 = int($beat * 1.5 * $SR);
	for my $i (0 .. $N - 1) {
		my $v = $lead[$i] // 0.0;
		$main[$i] = ($main[$i] // 0.0) + $v;
		if ($echo > 0.0) {
			my $j = ($i + $d1) % $N;
			$main[$j] = ($main[$j] // 0.0) + $v * $echo;
			$j = ($i + $d2) % $N;
			$main[$j] = ($main[$j] // 0.0) + $v * $echo * 0.4;
		}
	}

	normalize(\@main, 0.82);

	my $fade_in = int(0.005 * $SR);
	my $fade_out = int(0.012 * $SR);
	for my $i (0 .. $fade_in - 1) {
		$main[$i] = ($main[$i] // 0.0) * ($i / $fade_in);
	}
	for my $i (0 .. $fade_out - 1) {
		my $idx = $N - 1 - $i;
		$main[$idx] = ($main[$idx] // 0.0) * ($i / $fade_out);
	}
	return \@main;
}

# ---------------------------------------------------------------------------
# BGM
# ---------------------------------------------------------------------------

my @melody_title = (
	[74,2],[77,1],[81,1],[79,2],[77,1],[76,1],
	[77,1.5],[76,0.5],[74,2],[72,1],[74,1],[0,2],
	[81,2],[79,1],[77,1],[76,2],[74,2],
	[77,1],[79,1],[81,2],[74,1],[72,1],[74,2],
);

my @m1a = ([69,.5],[72,.5],[76,.5],[81,.5],[79,.5],[76,.5],[74,.5],[72,.5],
	[72,.5],[74,.5],[76,.5],[79,.5],[76,1],[74,1]);
my @m1b = ([76,.5],[79,.5],[81,.5],[83,.5],[81,.5],[79,.5],[76,.5],[74,.5],
	[76,1.5],[74,.5],[72,1],[69,1]);
my @melody_stage1 = (@m1a, @m1b, @m1a, @m1b, @m1a, @m1b, @m1a, @m1b);

my @m2a = ([74,2],[77,1],[81,2],[79,1],[77,2]);
my @m2b = ([74,2],[72,1],[74,1],[77,2],[0,2]);
my @m2c = ([81,1.5],[79,.5],[77,2],[76,1],[74,1],[0,2]);
my @m2d = ([77,1],[79,1],[81,2],[74,1],[72,1],[74,2]);
my @melody_stage2 = (@m2a, @m2b, @m2c, @m2d, @m2a, @m2b, @m2c, @m2d);

my @m3a = ([76,.5],[76,.5],[79,.5],[76,.5],[81,.5],[79,.5],[76,.5],[74,.5],
	[76,.5],[79,.5],[83,.5],[81,.5],[79,1],[76,1]);
my @m3b = ([83,.5],[81,.5],[79,.5],[81,.5],[83,.5],[86,.5],[83,.5],[81,.5],
	[79,1],[76,1],[74,1],[76,1]);
my @melody_stage3 = (@m3a, @m3b, @m3a, @m3b, @m3a, @m3b, @m3a, @m3b);

my @mba = ([76,.5],[77,.5],[76,.5],[71,.5],[76,.5],[79,.5],[77,.5],[76,.5],
	[83,.5],[81,.5],[79,.5],[77,.5],[76,1],[71,1]);
my @mbb = ([76,.5],[79,.5],[83,.5],[84,.5],[83,.5],[79,.5],[76,.5],[74,.5],
	[71,1],[74,1],[76,2]);
my @melody_boss = (@mba, @mbb, @mba, @mbb, @mba, @mbb, @mba, @mbb);

my %chords_title  = (name => 'title',  bpm => 84,  bars => 8,  chords => [[50,'m'],[46,'M'],[41,'M'],[48,'M']], melody => \@melody_title,  arp_8th => 1, arp_amp => 0.035, pad => 1, drums => 0, lead_amp => 0.085, lead_wave => 'tri', echo => 0.30);
my %chords_stage1 = (name => 'stage1', bpm => 140, bars => 16, chords => [[45,'m'],[41,'M'],[48,'M'],[43,'M']], melody => \@melody_stage1, arp_amp => 0.045, drums => 1, lead_amp => 0.09, lead_wave => 'pulse', echo => 0.18);
my %chords_stage2 = (name => 'stage2', bpm => 118, bars => 16, chords => [[50,'m'],[46,'M'],[41,'M'],[48,'M']], melody => \@melody_stage2, arp_amp => 0.04, pad => 1, drums => 1, lead_amp => 0.08, lead_wave => 'tri', echo => 0.24);
my %chords_stage3 = (name => 'stage3', bpm => 152, bars => 16, chords => [[52,'m'],[48,'M'],[43,'M'],[50,'M']], melody => \@melody_stage3, arp_amp => 0.05, drums => 2, lead_amp => 0.09, lead_wave => 'pulse', echo => 0.16);
my %chords_boss   = (name => 'boss',   bpm => 168, bars => 16, chords => [[52,'m'],[48,'M'],[47,'M'],[50,'M']], melody => \@melody_boss,   arp_amp => 0.055, drums => 2, lead_amp => 0.10, lead_wave => 'saw', echo => 0.14);

for my $track (\%chords_title, \%chords_stage1, \%chords_stage2, \%chords_stage3, \%chords_boss) {
	my $buf = compose(%$track);
	write_wav("$OUT/bgm_$track->{name}.wav", $buf);
}

# ---------------------------------------------------------------------------
# SFX
# ---------------------------------------------------------------------------

sub new_buf {
	my ($seconds) = @_;
	my @b;
	$#b = int($seconds * $SR) - 1;
	return \@b;
}

sub finish_sfx {
	my ($name, $buf, $peak) = @_;
	normalize($buf, $peak // 0.72);
	write_wav("$OUT/sfx_$name.wav", $buf);
}

# jump: rising square blip
{
	my $b = new_buf(0.15);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 300.0 + 520.0 * ($t / 0.15);
		my $env = exp(-9.0 * $t) * (1.0 - $t / 0.15);
		$b->[$i] = (($phase - floor($phase)) < 0.5 ? 1 : -1) * $env * 0.6;
		$phase += $f / $SR;
	}
	finish_sfx('jump', $b, 0.6);
}

# shoot: quick descending zap
{
	my $b = new_buf(0.09);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 1200.0 - 720.0 * ($t / 0.09);
		my $env = exp(-18.0 * $t);
		$b->[$i] = (($phase - floor($phase)) < 0.25 ? 1 : -1) * $env * 0.55;
		$phase += $f / $SR;
	}
	finish_sfx('shoot', $b, 0.62);
}

# hurt: descending saw + noise
{
	my $b = new_buf(0.30);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 240.0 - 160.0 * ($t / 0.30);
		my $env = exp(-6.0 * $t) * (1.0 - $t / 0.30);
		$b->[$i] = (2.0 * ($phase - floor($phase)) - 1.0) * $env * 0.5;
		$phase += $f / $SR;
	}
	add_noise($b, 0.0, 0.12, 0.25, 8.0);
	finish_sfx('hurt', $b, 0.68);
}

# enemy shot
{
	my $b = new_buf(0.13);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 260.0 - 120.0 * ($t / 0.13);
		my $env = exp(-12.0 * $t);
		$b->[$i] = (($phase - floor($phase)) < 0.5 ? 1 : -1) * $env * 0.45;
		$phase += $f / $SR;
	}
	finish_sfx('enemy_shot', $b, 0.6);
}

# boss shot: heavy descending blast
{
	my $b = new_buf(0.28);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 210.0 - 140.0 * ($t / 0.28);
		my $env = exp(-7.0 * $t) * (1.0 - $t / 0.28);
		$b->[$i] = (2.0 * ($phase - floor($phase)) - 1.0) * $env * 0.42;
		$phase += $f / $SR;
	}
	add_noise($b, 0.0, 0.12, 0.25, 9.0);
	finish_sfx('boss_shot', $b, 0.7);
}

# enemy death: noise + falling tone
{
	my $b = new_buf(0.26);
	add_noise($b, 0.0, 0.18, 0.4, 7.0);
	my $phase = 0.0;
	for my $i (0 .. $#$b) {
		my $t = $i / $SR;
		my $f = 640.0 - 560.0 * ($t / 0.26);
		my $env = exp(-7.0 * $t) * (1.0 - $t / 0.26);
		$b->[$i] += (($phase - floor($phase)) < 0.5 ? 1 : -1) * $env * 0.3;
		$phase += $f / $SR;
	}
	finish_sfx('enemy_die', $b, 0.7);
}

# pickup: two bright notes
{
	my $b = new_buf(0.16);
	add_note($b, 0.0, 0.07, midi_freq(93), 0.5, 'square', 6.0, 0.5);
	add_note($b, 0.07, 0.09, midi_freq(100), 0.5, 'square', 6.0, 0.5);
	finish_sfx('pickup', $b, 0.6);
}

# heal: rising arpeggio
{
	my $b = new_buf(0.38);
	my @notes = (72, 76, 79, 84);
	for my $i (0 .. $#notes) {
		add_note($b, $i * 0.08, 0.11, midi_freq($notes[$i]), 0.4, 'tri', 4.0);
	}
	finish_sfx('heal', $b, 0.62);
}

# boss hit: short crunch
{
	my $b = new_buf(0.10);
	add_noise($b, 0.0, 0.05, 0.35, 14.0);
	add_note($b, 0.0, 0.07, 150.0, 0.35, 'square', 12.0, 0.5);
	finish_sfx('boss_hit', $b, 0.62);
}

# boss death: long rumble and falling sweep
{
	my $b = new_buf(0.85);
	add_noise($b, 0.0, 0.75, 0.5, 2.5);
	add_sweep($b, 0.0, 0.8, 220.0, 35.0, 0.45, 2.2);
	finish_sfx('boss_die', $b, 0.78);
}

# stage clear fanfare
{
	my $b = new_buf(0.95);
	my @notes = (72, 76, 79, 84, 88, 91);
	for my $i (0 .. $#notes) {
		add_note($b, $i * 0.12, 0.20, midi_freq($notes[$i]), 0.35, 'square', 2.0, 0.25);
		add_note($b, $i * 0.12 + 0.02, 0.18, midi_freq($notes[$i] - 12), 0.12, 'tri', 2.0);
	}
	finish_sfx('clear', $b, 0.72);
}

# game over: descending minor phrase
{
	my $b = new_buf(1.15);
	my @notes = (69, 65, 62, 57);
	for my $i (0 .. $#notes) {
		add_note($b, $i * 0.25, 0.30, midi_freq($notes[$i]), 0.32, 'saw', 1.8);
		add_note($b, $i * 0.25, 0.28, midi_freq($notes[$i] - 12), 0.12, 'tri', 1.5);
	}
	finish_sfx('gameover', $b, 0.68);
}

# menu blip
{
	my $b = new_buf(0.07);
	add_note($b, 0.0, 0.06, midi_freq(96), 0.4, 'square', 10.0, 0.25);
	finish_sfx('menu', $b, 0.55);
}

# landing thud
{
	my $b = new_buf(0.12);
	add_sweep($b, 0.0, 0.10, 120.0, 55.0, 0.45, 9.0);
	add_noise($b, 0.0, 0.06, 0.15, 18.0);
	finish_sfx('land', $b, 0.55);
}

print "audio generation complete\n";
