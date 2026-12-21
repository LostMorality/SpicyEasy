#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
patches_json="$1"
xpui="$2"
work="$(mktemp -d)"
(cd "$here" && go build -o "$work/patchtest" .)
python3 -I "$here/spotx_ref.py" "$patches_json" "$xpui" "$work/ref.js"
"$work/patchtest" "$here/../../extension/patches/adfree-patch.ini" xpui.js "$xpui" "$work/re2.js" | sed 's/ find=.*//'
cmp "$work/ref.js" "$work/re2.js"
echo "RE2 port output is identical to SpotX output"
node --check "$work/re2.js"
echo "patched file parses"
