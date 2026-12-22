#!/bin/bash
# Host test for the release zip. A zip made by tools/package.sh holds the kext and LICENSE, the checker rejects a
# zip without LICENSE (the 1.2.0 release), and the CI workflow builds the zip through the script.
# Needs bash and python3. Writes only to a temporary folder.
set -u
cd "$(dirname "$0")/.."
PY=$(command -v python3 || command -v python)
tmp=$(mktemp -d)
bad=0
check() { if [ "$2" = 0 ]; then echo "ok   $1"; else echo "FAIL $1"; bad=1; fi; }

tools/package.sh "$tmp/good.zip" > /dev/null 2>&1
check "package.sh writes a zip" $?
tools/check-release-zip.sh "$tmp/good.zip" LegionI2CArrowLake.kext/Contents/Info.plist LICENSE 2> /dev/null
check "the zip holds the kext's Info.plist and LICENSE" $?
"$PY" -I -c 'import sys,zipfile; z=zipfile.ZipFile(sys.argv[1]); sys.exit(0 if z.read("LICENSE")==open("LICENSE","rb").read() and z.read("LegionI2CArrowLake.kext/Contents/Info.plist")==open("LegionI2CArrowLake.kext/Contents/Info.plist","rb").read() else 1)' "$tmp/good.zip"
check "both files in the zip are the repo's files" $?

# the 1.2.0 zip: the kext only
"$PY" -I -c 'import sys,zipfile; zipfile.ZipFile(sys.argv[1],"w").write("LegionI2CArrowLake.kext/Contents/Info.plist","LegionI2CArrowLake.kext/Contents/Info.plist")' "$tmp/old.zip"
! tools/check-release-zip.sh "$tmp/old.zip" LegionI2CArrowLake.kext/Contents/Info.plist LICENSE 2> /dev/null
check "a zip without LICENSE is rejected" $?
tools/check-release-zip.sh "$tmp/old.zip" LegionI2CArrowLake.kext/Contents/Info.plist 2> /dev/null
check "the checker accepts a name that is there" $?

grep -q 'tools/package.sh' .github/workflows/package.yml
check "the workflow builds the zip with tools/package.sh" $?
grep -q 'tests/package_test.sh' .github/workflows/package.yml
check "the workflow runs this test" $?
exit $bad
