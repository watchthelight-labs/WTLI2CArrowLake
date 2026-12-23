#!/bin/bash
# Makes the release zip: the kext folder and the LICENSE, then checks that both are in it.
# Usage: tools/package.sh <zip to write>      (for example LegionI2CArrowLake-1.2.0.zip)
set -euo pipefail
[ $# -eq 1 ] || { echo "usage: $0 <zip to write>" >&2; exit 2; }
here=$(cd "$(dirname "$0")/.." && pwd)
zip=$1
PY=$(command -v python3 || command -v python)
rm -f "$zip"
"$PY" -I - "$zip" "$here" <<'PYEOF'
import sys, zipfile
zip_path, root = sys.argv[1:3]
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
    z.writestr("LegionI2CArrowLake.kext/", "")
    z.writestr("LegionI2CArrowLake.kext/Contents/", "")
    z.write(root + "/LegionI2CArrowLake.kext/Contents/Info.plist", "LegionI2CArrowLake.kext/Contents/Info.plist")
    z.write(root + "/LICENSE", "LICENSE")
PYEOF
"$here/tools/check-release-zip.sh" "$zip" LegionI2CArrowLake.kext/Contents/Info.plist LICENSE
echo "$zip"
