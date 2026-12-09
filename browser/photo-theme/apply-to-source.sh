#!/usr/bin/env bash
# Apply this local revision to the already assembled, unmodified Anemoia Photo stage.
set -euo pipefail
if [[ $# != 1 || ! -d "$1" ]]; then
    printf 'usage: %s path/to/assembled-anemoia-source\n' "$0" >&2
    exit 2
fi
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd -- "$1"
shasum -a 256 -c "$here/checks/base-files.sha256"
git apply --check -- "$here/anemoia-photo-theme.patch"
git apply -- "$here/anemoia-photo-theme.patch"
python3 "$here/checks/check_palette.py" crates/ui-egui/src/anemoia-photo.theme.json
shasum -a 256 -c "$here/checks/settings-base-files.sha256"
git apply --check -- "$here/anemoia-photo-settings.patch"
git apply -- "$here/anemoia-photo-settings.patch"
