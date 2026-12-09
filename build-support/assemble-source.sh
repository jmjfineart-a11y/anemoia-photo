#!/usr/bin/env bash
set -euo pipefail
test "$(git -C .upstream rev-parse HEAD)" = 618d1b93812fb266ce4be52c345dc55b2d26bccd
test ! -e .source
mkdir .source
git -C .upstream archive HEAD | tar -x -C .source
# Keep only the Anemoia workflow, fixture and original geometric icon.
rm -rf .source/.github .source/docs/brand .source/assets/app-icon
tar -xzf build-support/anemoia-overlay.tar.gz -C .source
(cd .source && shasum -a 256 -c ../build-support/overlay-files.txt)
test -f .source/Cargo.lock
test -f .source/LICENSE-MIT
test -f .source/LICENSE-APACHE
test -f .source/assets/fonts/OFL-Megrim.txt
