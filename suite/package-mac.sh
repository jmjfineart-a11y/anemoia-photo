#!/usr/bin/env bash
set -euo pipefail
kit="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
app_id="${1:?Missing app ID}"
source_root="${2:?Missing source root}"
dist="${3:?Missing output directory}"
[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || { echo "Expected a native Apple Silicon Mac" >&2; exit 2; }
[[ "$app_id" != photo ]] || { echo "Photo has its own workflow" >&2; exit 2; }
[[ "$source_root" = /* && "$dist" = /* && ! -e "$dist" ]] || { echo "Use absolute paths and a new output directory" >&2; exit 2; }
python3 "$kit/assemble.py" "$app_id" --output "$source_root"
cd "$source_root/$app_id"
unset APPLE_ID APPLE_PASSWORD APPLE_TEAM_ID MACOS_KEYCHAIN
export MACOS_SIGN_IDENTITY=- CARGO_INCREMENTAL=0
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
export CARGO_PROFILE_RELEASE_STRIP=debuginfo
export CARGO_TARGET_DIR="$PWD/target" DIST="$dist"
if [[ -f rust-toolchain.toml ]]; then
  toolchain="$(sed -n 's/^channel = "\([^"]*\)"$/\1/p' rust-toolchain.toml)"
else
  toolchain=stable
fi
[[ "$toolchain" =~ ^(stable|[0-9]+\.[0-9]+\.[0-9]+)$ ]] || { echo "Unsupported Rust toolchain" >&2; exit 2; }
rustup toolchain install "$toolchain" --profile minimal --target aarch64-apple-darwin
export RUSTUP_TOOLCHAIN="$toolchain"
rustc --version --verbose
mkdir "$dist"
bash packaging/macos/package.sh --arch aarch64
shopt -s nullglob
apps=("$CARGO_TARGET_DIR"/macos-package/*.app)
images=("$dist"/*-macos-aarch64.dmg)
[[ ${#apps[@]} -eq 1 && ${#images[@]} -eq 1 ]] || { echo "Expected one app and one disk image" >&2; exit 1; }
app="${apps[0]}"
image="${images[0]}"
[[ "${app##*/}" == 'Anemoia '*'.app' ]] || { echo "Unexpected app name" >&2; exit 1; }
codesign --verify --strict --deep "$app"
binary="$(/usr/libexec/PlistBuddy -c 'Print CFBundleExecutable' "$app/Contents/Info.plist")"
test "$(lipo -archs "$app/Contents/MacOS/$binary")" = arm64
hdiutil verify "$image"
(cd "$dist" && shasum -a 256 "${image##*/}" > "${image##*/}.sha256")
