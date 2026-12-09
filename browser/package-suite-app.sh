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
bash packaging/web/package.sh
shopt -s nullglob
zips=("$DIST"/*-web-*.zip)
[[ "${#zips[@]}" -eq 1 ]]
unzip -tq "${zips[0]}"
cp "${zips[0]}" "$workspace/Anemoia-$app-Browser.zip"
(cd "$workspace" && sha256sum "Anemoia-$app-Browser.zip" > "Anemoia-$app-Browser.zip.sha256")
