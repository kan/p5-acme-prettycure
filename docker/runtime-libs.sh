#!/bin/bash
# Gathers, in the build stage of docker/Dockerfile, the shared libraries that Perl and the XS modules are
# linked to and that the distroless image does not have (#87), with their Debian packages, into a tree
# the image copies as it is.
#
# Usage: runtime-libs.sh DISTROLESS OUT
#
#   DISTROLESS  a directory with the os-release and the /var/lib/dpkg/status.d of the distroless image
#   OUT         the tree: OUT/usr/lib/... and OUT/var/lib/dpkg/status.d/<package>
#
# The libraries are not listed by hand: ldd finds them, for perl and every .so under /usr/local/lib/perl5,
# so that a module that comes to link a new library takes it along. All the files of each package are
# copied (the library, its links and its copyright), and its entry of the dpkg status is written to
# status.d, as distroless writes its own: Grype reads the packages from there, so that the libraries
# copied in are scanned as those of the image are.
#
# A package distroless has is copied too when the build has a newer version of it (the build is upgraded,
# distroless is as it was made), whether Perl links it or not: the fixes of Debian since distroless was
# made get into the image (the Grype scan of ci.yml fails on a fixed vulnerability of high or critical),
# and Perl and the modules run on the libraries they were built against.
set -euo pipefail

distroless="$1"
out="$2"

# The libraries are of the Debian of the build: the image has to be on the same one.
# shellcheck source=/dev/null
want="$(. /etc/os-release && echo "$VERSION_ID")"
# shellcheck source=/dev/null
got="$(. "$distroless/os-release" && echo "$VERSION_ID")"
if [ "$want" != "$got" ]; then
    echo "the build is on Debian $want, distroless on Debian $got: use the same (docker/Dockerfile)" >&2
    exit 1
fi

mkdir -p "$out/var/lib/dpkg/status.d"

# The packages of the libraries Perl links, and those of distroless. Perl's own library (libperl.so under
# /usr/local) is in no package: it is copied with /usr/local/lib/perl5. dpkg -S fails on a library of
# no package.
{
    find /usr/local/bin/perl /usr/local/lib/perl5 -type f \( -name perl -o -name '*.so' -o -name '*.so.*' \) \
        -exec ldd {} + 2>/dev/null |
        sed -n 's/.*=> \(\/[^ ]*\) (0x.*/\1/p' |
        xargs realpath |
        grep -v '^/usr/local/' |
        sort -u |
        xargs dpkg -S |
        cut -d: -f1
    find "$distroless/status.d" -type f ! -name '*.md5sums' -printf '%f\n'
} |
    sort -u |
    while read -r pkg; do
        # A package of distroless the build does not have is left as it is.
        if [ "$(dpkg-query -W -f '${db:Status-Abbrev}' "$pkg" 2>/dev/null)" != 'ii ' ]; then
            echo "not in the build: $pkg"
            continue
        fi
        built="$(dpkg-query -W -f '${Version}' "$pkg")"
        have="$distroless/status.d/$pkg"
        if [ -e "$have" ]; then
            had="$(sed -n 's/^Version: //p' "$have")"
            if ! dpkg --compare-versions "$built" gt "$had"; then
                echo "in distroless: $pkg $had"
                continue
            fi
            echo "newer than distroless ($had): $pkg $built"
        else
            echo "copied: $pkg $built"
        fi
        # Directories are made for the files in them. A file listed but not there is one the slim image
        # of Debian leaves out (the documentation but the copyright, by dpkg's path-exclude).
        dpkg-query -L "$pkg" |
            while read -r file; do
                if [ -L "$file" ] || [ -f "$file" ]; then echo "$file"; fi
            done |
            xargs cp -a --parents -t "$out"
        dpkg-query -s "$pkg" >"$out/var/lib/dpkg/status.d/$pkg"
    done
