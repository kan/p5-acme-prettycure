#!/bin/sh
# Counts the vulnerabilities of the Alpine packages of an image of docker/Dockerfile that Alpine has a
# fix for, in a report of Grype (`-o json`), and prints `count=<n>` (for $GITHUB_OUTPUT). They are listed
# on the standard error. Only the packages of apk are counted: a build of the image again, with the
# packages of the day, can fix them, not those of Perl and the modules (built from their source).
#
# Used by image-scan.yml, to tell whether to build the image again, and by image.yml, to push one built
# again only if it has fewer.
#
# Usage: scripts/count-fixable.sh REPORT
set -eu

fixed="$(jq -c '[.matches[] | select(.artifact.type == "apk" and .vulnerability.fix.state == "fixed")]' "$1")"
printf '%s\n' "$fixed" \
    | jq -r '.[] | "\(.vulnerability.id) \(.artifact.name) \(.artifact.version) -> \(.vulnerability.fix.versions | join(", "))"' >&2
echo "count=$(printf '%s\n' "$fixed" | jq length)"
