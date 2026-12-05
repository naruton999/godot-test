#!/usr/bin/env perl
# Regenerates the three ASCII stage files.
# Usage: perl tools/make_levels.pl
use strict;
use warnings;
use FindBin;

my $W = 80;
my $H = 17;
my $OUT = "$FindBin::Bin/../levels";
mkdir $OUT unless -d $OUT;

my %stages = (
	1 => {
		pits => [[24,26],[47,49],[66,68]],
		platforms => [
			[7,12,4],[14,10,3],[20,12,3],[28,12,3],[32,13,4],[37,10,4],
			[43,13,2],[51,12,4],[55,9,4],[60,12,3],[71,12,3],[75,9,4],[78,12,2],
		],
		spikes => [[35,14],[36,14],[57,14],[58,14]],
		walkers => [[14,14],[33,14],[52,14],[72,14]],
		drones => [[18,8],[41,6],[62,8]],
		turrets => [],
		heal => [50,13],
		stars => [[24,12],[25,12],[26,12],[47,12],[48,12],[49,12],[66,12],[67,12],[68,12]],
		player => [2,13],
		goal => [78,14],
	},
	2 => {
		pits => [[20,22],[34,36],[48,50],[60,62]],
		platforms => [
			[5,12,4],[11,10,3],[16,13,3],[23,12,3],[28,9,4],[33,13,2],
			[39,12,4],[45,10,4],[52,13,3],[57,12,2],[63,11,4],[69,9,3],[74,12,3],
		],
		spikes => [[26,14],[27,14],[42,14],[43,14],[67,14],[68,14]],
		walkers => [[8,14],[31,14],[44,14],[57,14],[71,14]],
		drones => [[15,8],[28,6],[46,7],[64,8]],
		turrets => [[18,14],[39,11],[54,14],[74,11]],
		movers => [[30,7],[66,8]],
		heal => [45,9],
		stars => [[20,12],[21,12],[22,12],[34,12],[35,12],[36,12],[48,12],[49,12],[50,12],[60,12],[61,12],[62,12]],
		player => [2,13],
		goal => [78,14],
	},
	3 => {
		pits => [[18,20],[30,32],[42,44]],
		platforms => [
			[6,12,4],[12,10,3],[17,13,2],[22,12,3],[27,9,3],[33,13,2],
			[38,11,4],[45,13,2],[50,12,3],[56,10,3],[62,12,2],[68,10,3],[74,12,2],
		],
		spikes => [[25,14],[26,14],[39,14],[40,14],[53,14]],
		walkers => [[10,14],[23,14],[38,14],[52,14]],
		drones => [[15,7],[29,6],[47,7],[57,5]],
		turrets => [[35,14],[48,14],[58,14]],
		heal => [50,11],
		stars => [[18,12],[19,12],[20,12],[30,12],[31,12],[32,12],[42,12],[43,12],[44,12]],
		player => [2,13],
		boss => [70,7],
	},
);

for my $n (1, 2, 3) {
	my $s = $stages{$n};
	my @g = map { [ (' ') x $W ] } 1 .. $H;

	for my $x (0 .. $W - 1) {
		$g[15][$x] = '#';
		$g[16][$x] = '#';
	}
	for my $pit (@{ $s->{pits} }) {
		for my $x ($pit->[0] .. $pit->[1]) {
			$g[15][$x] = ' ';
			$g[16][$x] = ' ';
		}
	}
	for my $p (@{ $s->{platforms} }) {
		my ($x, $y, $w) = @$p;
		for my $i (0 .. $w - 1) {
			$g[$y][$x + $i] = '=';
		}
	}

	my @stars = @{ $s->{stars} };
	for my $p (@{ $s->{platforms} }) {
		my ($x, $y, $w) = @$p;
		push @stars, [$x + 1, $y - 1] if $w >= 2;
		push @stars, [$x + $w - 1, $y - 1] if $w >= 4;
	}

	my %placed;
	sub put {
		my ($g, $x, $y, $ch, $label) = @_;
		if ($x < 0 || $x >= $W || $y < 0 || $y >= $H) {
			warn "out of bounds $label at $x,$y\n";
			return;
		}
		return if $ch eq 'S' and $g->[$y][$x] eq 'S';
		if ($g->[$y][$x] ne ' ' and $ch ne '#') {
			warn "overlap $label at $x,$y (existing '$g->[$y][$x]')\n";
			return;
		}
		$g->[$y][$x] = $ch;
	}

	for my $st (@stars) { put(\@g, $st->[0], $st->[1], 'S', 'star'); }
	put(\@g, @{ $s->{heal} }, 'H', 'heal') if $s->{heal};
	for my $sp (@{ $s->{spikes} }) { put(\@g, $sp->[0], $sp->[1], '^', 'spike'); }
	for my $e (@{ $s->{walkers} }) { put(\@g, $e->[0], $e->[1], 'E', 'walker'); }
	for my $e (@{ $s->{drones} }) { put(\@g, $e->[0], $e->[1], 'F', 'drone'); }
	for my $e (@{ $s->{turrets} }) { put(\@g, $e->[0], $e->[1], 'T', 'turret'); }
	for my $e (@{ $s->{movers} || [] }) { put(\@g, $e->[0], $e->[1], 'M', 'mover'); }
	put(\@g, @{ $s->{player} }, 'P', 'player');
	put(\@g, @{ $s->{goal} }, 'G', 'goal') if $s->{goal};
	put(\@g, @{ $s->{boss} }, 'B', 'boss') if $s->{boss};

	my $path = "$OUT/stage$n.txt";
	open(my $fh, '>', $path) or die "$path: $!";
	for my $y (0 .. $H - 1) {
		print $fh join('', @{ $g[$y] }), "\n";
	}
	close $fh;
	print "wrote $path\n";
}
