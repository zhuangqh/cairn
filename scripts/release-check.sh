#!/bin/sh
# Stop a release before the build when it could not be offered as an update.
# Run through `make release-check VERSION=x.y.z`.
#
# Environment:
#   APPCAST_BASE   update feed holding earlier releases   (default: docs/appcast.xml)
set -eu

version="${1:?usage: release-check.sh <version>}"
feed="${APPCAST_BASE:-docs/appcast.xml}"
plist="Cairn/Support/Info-macOS.plist"

fail() {
    echo "release-check: $*" >&2
    exit 1
}

setting() {
    sed -n "s/^ *$1: *\"\\(.*\\)\" *\$/\\1/p" project.yml
}

marketing=$(setting MARKETING_VERSION)
build=$(setting CURRENT_PROJECT_VERSION)

[ "$marketing" = "$version" ] ||
    fail "version $version does not match MARKETING_VERSION \"$marketing\" in project.yml"

case "$build" in
    ''|*[!0-9]*) fail "CURRENT_PROJECT_VERSION \"$build\" in project.yml must be a whole number" ;;
esac

[ -s "release-notes/$version.md" ] ||
    fail "release-notes/$version.md is missing or empty"

key=$(/usr/libexec/PlistBuddy -c 'Print :SUPublicEDKey' "$plist" 2>/dev/null || true)
[ -n "$key" ] ||
    fail "SUPublicEDKey is empty in $plist; see docs/development.md, Update signing key"

# Sparkle compares build numbers, so an update must carry a higher one.
if [ -f "$feed" ]; then
    latest=$(sed -n 's/.*<sparkle:version>\([0-9][0-9]*\)<\/sparkle:version>.*/\1/p' "$feed" | sort -n | tail -1)
    if [ -n "$latest" ] && [ "$build" -le "$latest" ]; then
        fail "CURRENT_PROJECT_VERSION $build must be greater than $latest, the newest build in $feed"
    fi
fi

echo "release-check: $version (build $build) is ready to release"
