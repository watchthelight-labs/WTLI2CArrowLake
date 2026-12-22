#!/bin/bash
# Fails unless every name given is an entry of the zip. Used by tools/package.sh and by CI.
# Usage: tools/check-release-zip.sh <zip> <entry> [<entry>...]
set -euo pipefail
[ $# -ge 2 ] || { echo "usage: $0 <zip> <entry> [<entry>...]" >&2; exit 2; }
PY=$(command -v python3 || command -v python)
"$PY" -I - "$@" <<'PYEOF'
import sys, zipfile
names = set(zipfile.ZipFile(sys.argv[1]).namelist())
missing = [n for n in sys.argv[2:] if n not in names]
if missing:
    print("%s: missing %s" % (sys.argv[1], ", ".join(missing)), file=sys.stderr)
    sys.exit(1)
PYEOF
