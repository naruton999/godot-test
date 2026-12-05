#!/usr/bin/env bash
# STARSWEEP build helper.
#
# Usage:
#   ./tools/build.sh macos [--debug] [--install-templates]
#   ./tools/build.sh windows [--debug] [--install-templates]
#   ./tools/build.sh linux [--debug] [--install-templates]
#   ./tools/build.sh web [--debug] [--install-templates]
#   ./tools/build.sh all [--debug] [--install-templates]
#
# Environment:
#   GODOT_BIN                Godot editor/runtime binary to use
#   APPLE_SIGN_IDENTITY      "Developer ID Application: ..." (optional)
#   APPLE_ID                 Apple ID for notarization (optional)
#   APPLE_TEAM_ID            Apple team ID for notarization (optional)
#   APPLE_APP_PASSWORD       App-specific password for notarization (optional)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$PROJECT_DIR/build"

TARGET=""
MODE="release"
INSTALL_TEMPLATES=0

usage() {
	cat <<'EOF'
Usage: ./tools/build.sh <macos|windows|linux|web|all> [options]

Options:
  --debug               Export a debug build instead of release.
  --install-templates   Download the matching Godot export templates if missing.
  -h, --help            Show this help.

Examples:
  ./tools/build.sh macos
  ./tools/build.sh all --install-templates
EOF
}

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
	case "$1" in
		macos|windows|linux|web|all) TARGET="$1" ;;
		--debug) MODE="debug" ;;
		--install-templates) INSTALL_TEMPLATES=1 ;;
		-h|--help) usage; exit 0 ;;
		*) die "Unknown argument: $1" ;;
	esac
	shift
done
TARGET="${TARGET:-macos}"

[[ -f "$PROJECT_DIR/project.godot" ]] || die "project.godot not found in $PROJECT_DIR"

find_godot() {
	if [[ -n "${GODOT_BIN:-}" ]]; then
		[[ -x "$GODOT_BIN" ]] || die "GODOT_BIN is not executable: $GODOT_BIN"
		printf '%s\n' "$GODOT_BIN"
		return 0
	fi
	local candidate
	for candidate in godot godot4 godot4.7; do
		if command -v "$candidate" >/dev/null 2>&1; then
			command -v "$candidate"
			return 0
		fi
	done
	for candidate in "/Applications/Godot.app/Contents/MacOS/Godot" "$HOME/Applications/Godot.app/Contents/MacOS/Godot"; do
		if [[ -x "$candidate" ]]; then
			printf '%s\n' "$candidate"
			return 0
		fi
	done
	return 1
}

GODOT="$(find_godot || true)"
[[ -n "$GODOT" ]] || die "Godot 4.7 not found. Set GODOT_BIN=/path/to/Godot."

VERSION_LINE="$("$GODOT" --version 2>/dev/null | head -n 1 | tr -d '\r')"
[[ -n "$VERSION_LINE" ]] || die "Could not read the Godot version."
TEMPLATE_VERSION="${VERSION_LINE%%.official*}"
TEMPLATE_VERSION="${TEMPLATE_VERSION%%.custom_build*}"
RELEASE_TAG="$(printf '%s' "$TEMPLATE_VERSION" | sed -E 's/^([0-9]+\.[0-9]+\.[0-9]+)\./\1-/')"

if [[ "$(uname -s)" == "Darwin" ]]; then
	TEMPLATES_ROOT="$HOME/Library/Application Support/Godot/export_templates"
else
	TEMPLATES_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates"
fi
TEMPLATES_DIR="$TEMPLATES_ROOT/$TEMPLATE_VERSION"

install_templates() {
	command -v curl >/dev/null 2>&1 || die "curl is required to download templates."
	command -v unzip >/dev/null 2>&1 || die "unzip is required to install templates."

	local tag="$RELEASE_TAG"
	local url="https://github.com/godotengine/godot/releases/download/${tag}/Godot_v${tag}_export_templates.tpz"
	local tmp
	tmp="$(mktemp -d)"
	trap 'rm -rf "$tmp"' EXIT

	warn "Downloading Godot $TEMPLATE_VERSION export templates (~1.2 GB) from GitHub..."
	curl -fL --retry 3 --progress-bar -o "$tmp/templates.tpz" "$url" || die "Template download failed: $url"
	log "Extracting export templates..."
	unzip -q "$tmp/templates.tpz" -d "$tmp/unpack" || die "Could not extract templates."
	[[ -d "$tmp/unpack/templates" ]] || die "Unexpected template archive layout."
	mkdir -p "$TEMPLATES_DIR"
	cp -R "$tmp/unpack/templates/." "$TEMPLATES_DIR/"
	[[ -f "$TEMPLATES_DIR/version.txt" ]] || die "Template installation is incomplete."
	rm -rf "$tmp"
	trap - EXIT
	log "Installed export templates: $TEMPLATES_DIR"
}

if [[ ! -d "$TEMPLATES_DIR" ]] || [[ ! -f "$TEMPLATES_DIR/version.txt" ]]; then
	if [[ "$INSTALL_TEMPLATES" -eq 1 ]]; then
		install_templates
	else
		die "Godot export templates are missing for $TEMPLATE_VERSION.
Install them with: ./tools/build.sh $TARGET --install-templates
(or install them from the Godot editor: Editor > Manage Export Templates)."
	fi
fi

TEMPLATE_VERSION_FILE="$(tr -d '\r\n' < "$TEMPLATES_DIR/version.txt" 2>/dev/null || true)"
if [[ "$TEMPLATE_VERSION_FILE" != "$TEMPLATE_VERSION" ]]; then
	warn "Template version '$TEMPLATE_VERSION_FILE' does not match Godot '$TEMPLATE_VERSION'. Exports may fail."
fi

require_template() {
	local file="$1"
	[[ -f "$TEMPLATES_DIR/$file" ]] || die "Missing template '$file' in $TEMPLATES_DIR"
}

check_templates_for() {
	case "$1" in
		macos) require_template "macos.zip" ;;
		windows)
			if [[ "$MODE" == "debug" ]]; then
				require_template "windows_debug_x86_64.exe"
			else
				require_template "windows_release_x86_64.exe"
			fi
			;;
		linux)
			if [[ "$MODE" == "debug" ]]; then
				require_template "linux_debug.x86_64"
			else
				require_template "linux_release.x86_64"
			fi
			;;
		web)
			if [[ -f "$TEMPLATES_DIR/web_nothreads_${MODE}.zip" ]]; then
				return 0
			fi
			require_template "web_${MODE}.zip"
			;;
	esac
}

if [[ "${SKIP_IMPORT:-0}" != "1" ]]; then
	log "Importing project assets..."
	"$GODOT" --headless --path "$PROJECT_DIR" --import
fi

export_project() {
	local preset="$1"
	local output="$2"
	log "Exporting '$preset' ($MODE) -> $output"
	"$GODOT" --headless --path "$PROJECT_DIR" "--export-$MODE" "$preset" "$output"
}

make_zip() {
	local dir="$1"
	local name="$2"
	command -v zip >/dev/null 2>&1 || die "zip is required to package artifacts."
	(cd "$dir" && zip -qry "$name" . -x "$name")
}

sign_and_package_macos() {
	local out="$1"
	local app="$2"
	local zip_name="STARSWEEP-macos.zip"

	if [[ "$(uname -s)" == "Darwin" ]]; then
		command -v codesign >/dev/null 2>&1 || die "codesign not found. Install Xcode command line tools."
		if [[ -n "${APPLE_SIGN_IDENTITY:-}" ]]; then
			log "Signing with Developer ID: $APPLE_SIGN_IDENTITY"
			codesign --force --deep --options runtime --sign "$APPLE_SIGN_IDENTITY" "$app"
			if [[ -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_PASSWORD:-}" ]]; then
				log "Submitting for notarization (this can take a few minutes)..."
				local notarize_zip="$out/STARSWEEP-notarize.zip"
				ditto -c -k --keepParent "$app" "$notarize_zip"
				xcrun notarytool submit "$notarize_zip" \
					--apple-id "$APPLE_ID" \
					--team-id "$APPLE_TEAM_ID" \
					--password "$APPLE_APP_PASSWORD" \
					--wait
				rm -f "$notarize_zip"
				xcrun stapler staple "$app"
			else
				warn "Notarization skipped: set APPLE_ID, APPLE_TEAM_ID and APPLE_APP_PASSWORD."
			fi
		else
			log "Applying ad-hoc signature."
			codesign --force --deep --sign - "$app"
		fi
		ditto -c -k --keepParent "$app" "$out/$zip_name"
	else
		if [[ -d "$app/Contents/_CodeSignature" ]]; then
			log "Built-in ad-hoc signature found (signed on Linux)."
		else
			warn "The app is unsigned. On macOS, run: codesign --force --deep --sign - \"$app\""
		fi
		make_zip "$out" "$zip_name"
	fi
	log "macOS app: $app"
	log "macOS zip: $out/$zip_name"
}

build_macos() {
	check_templates_for macos
	local out="$BUILD_DIR/macos"
	rm -rf "$out"
	mkdir -p "$out"
	local app="$out/STARSWEEP.app"
	export_project "macOS" "$app"
	[[ -d "$app" ]] || die "macOS export did not produce STARSWEEP.app"
	[[ -f "$app/Contents/Info.plist" ]] || die "STARSWEEP.app is missing Info.plist"
	sign_and_package_macos "$out" "$app"
}

build_windows() {
	check_templates_for windows
	local out="$BUILD_DIR/windows"
	rm -rf "$out"
	mkdir -p "$out"
	local exe="$out/STARSWEEP.exe"
	export_project "Windows Desktop" "$exe"
	[[ -f "$exe" ]] || die "Windows export did not produce STARSWEEP.exe"
	make_zip "$out" "STARSWEEP-windows.zip"
	log "Windows exe: $exe"
	log "Windows zip: $out/STARSWEEP-windows.zip"
}

build_linux() {
	check_templates_for linux
	local out="$BUILD_DIR/linux"
	rm -rf "$out"
	mkdir -p "$out"
	local exe="$out/STARSWEEP.x86_64"
	export_project "Linux" "$exe"
	[[ -f "$exe" ]] || die "Linux export did not produce STARSWEEP.x86_64"
	chmod +x "$exe"
	make_zip "$out" "STARSWEEP-linux.zip"
	log "Linux binary: $exe"
	log "Linux zip:    $out/STARSWEEP-linux.zip"
}

build_web() {
	check_templates_for web
	local out="$BUILD_DIR/web"
	rm -rf "$out"
	mkdir -p "$out"
	export_project "Web" "$out/index.html"
	[[ -f "$out/index.html" ]] || die "Web export did not produce index.html"
	[[ -f "$out/index.wasm" ]] || warn "index.wasm was not found; check the export output."
	make_zip "$out" "STARSWEEP-web.zip"
	log "Web build: $out/index.html"
	log "Web zip:   $out/STARSWEEP-web.zip"
	log "Serve locally: (cd \"$out\" && python3 -m http.server 8000)"
}

case "$TARGET" in
	macos) build_macos ;;
	windows) build_windows ;;
	linux) build_linux ;;
	web) build_web ;;
	all)
		build_macos
		build_windows
		build_linux
		build_web
		;;
	*) die "Unknown target: $TARGET" ;;
esac

log "Done."
