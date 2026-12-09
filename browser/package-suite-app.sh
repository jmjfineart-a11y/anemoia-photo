#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
app="${1:?Specify a suite app ID}"
workspace="${RUNNER_TEMP:?Run inside a Linux CI workspace}"
[[ "$app" =~ ^[a-z]+$ && "$app" != photo ]]
python3 "$repo/suite/assemble.py" "$app" --output "$workspace/source"
src="$workspace/source/$app"
patch="$repo/browser/patches/$app.patch"
[[ -s "$patch" ]]
cd "$src"
git apply --check "$patch"
git apply "$patch"
pin=1.100.0
if [[ -f rust-toolchain.toml ]]; then
  pin="$(python3 -c 'import tomllib; print(tomllib.load(open("rust-toolchain.toml","rb"))["toolchain"]["channel"])')"
fi
[[ "$pin" =~ ^(stable|[0-9]+\.[0-9]+\.[0-9]+)$ ]]
rustup toolchain install "$pin" --profile minimal --target wasm32-unknown-unknown
export RUSTUP_TOOLCHAIN="$pin" CARGO_INCREMENTAL=0
export DIST="$workspace/anemoia-dist"
mkdir -p "$DIST"
if [[ -f craft-i18n.rev ]]; then
  rev="$(tr -d '[:space:]' < craft-i18n.rev)"
  [[ "$rev" =~ ^[a-f0-9]{40}$ ]]
  git init -q "$workspace/anemoia-i18n"
  git -C "$workspace/anemoia-i18n" fetch --depth 1 --no-tags https://github.com/storytold/craft-i18n.git "$rev"
  git -C "$workspace/anemoia-i18n" checkout -q --detach FETCH_HEAD
  [[ "$(git -C "$workspace/anemoia-i18n" rev-parse HEAD)" == "$rev" ]]
  export CRAFT_I18N_DIR="$workspace/anemoia-i18n" CRAFT_I18N_REQUIRED=1
fi
case "$app" in
  film|light|effect|ani) ;;
  *) cargo install trunk --version 0.22.2 --locked ;;
esac
# Match each upstream release's explicitly enabled web font bundle.
release=.github/workflows/release.yml
if [[ -f "$release" ]] && grep -Eq '^[[:space:]]*web-craft-fonts:[[:space:]]*true([[:space:]]|$)' "$release"; then
  font_ref="$(awk '$1 == "craft-fonts-ref:" {print $2; exit}' "$release")"
  [[ "$font_ref" =~ ^[a-f0-9]{40}$ ]]
  fonts="$workspace/anemoia-craft-fonts"
  git init -q "$fonts"
  git -C "$fonts" fetch --depth 1 --no-tags https://github.com/storytold/craft-fonts.git "$font_ref"
  git -C "$fonts" checkout -q --detach FETCH_HEAD
  [[ "$(git -C "$fonts" rev-parse HEAD)" == "$font_ref" ]]
  export CRAFT_FONTS_DIR="$fonts" CRAFT_FONTS_REQUIRED=1
fi
bash packaging/web/package.sh
shopt -s nullglob
zips=("$DIST"/*-web-*.zip)
[[ "${#zips[@]}" -eq 1 ]]
unzip -tq "${zips[0]}"
out="$workspace/Anemoia-$app-Browser.zip"
if unzip -Z1 "${zips[0]}" | grep -xE '(\./)?index\.html' >/dev/null; then
  # Ani and some upstream packages are flat; normalize to the launcher shape.
  stage="$workspace/wrapper"
  mkdir -p "$stage/anemoia-$app"
  unzip -q "${zips[0]}" -d "$stage/anemoia-$app"
  (cd "$stage" && zip -qr "$out" "anemoia-$app")
else
  cp "${zips[0]}" "$out"
fi
(cd "$workspace" && sha256sum "Anemoia-$app-Browser.zip" > "Anemoia-$app-Browser.zip.sha256")
