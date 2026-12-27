#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/package.sh
load_package
command -v zip >/dev/null || fail "zip is required"

mkdir -p releases
stage=$(mktemp -d "$PWD/releases/.waygate-build.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
copy_package "$stage/$ADDON_NAME"
archive="$PWD/releases/$ADDON_NAME-$VERSION.zip"
[[ ! -L "$archive" && ! -d "$archive" ]] || fail "Unsafe archive destination"
# -X removes platform-specific metadata; -r includes Art subdirectory.
(cd "$stage" && TZ=UTC zip -q -X -r package.zip "$ADDON_NAME" -x '*.DS_Store')
mv -f "$stage/package.zip" "$archive"
echo "Built $archive (Interface $INTERFACE)"
