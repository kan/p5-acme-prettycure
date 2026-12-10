#!/bin/sh
# Checks an image of docker/Dockerfile (#47): the command runs, the formats of the images are there, and,
# given a version, the command is of it. Run by the docker-image job of ci.yml and the image job of
# publish.yml, so that the two check the same things.
#
# Usage: scripts/check-docker-image.sh IMAGE [VERSION]
set -eu

image="$1"
version="${2:-}"

got="$(docker run --rm "$image" --version)"
echo "$got"
if [ -n "$version" ]; then
    case "$got" in
        *"(Acme::PrettyCure) $version") ;;
        *) echo "not the version $version" >&2; exit 1 ;;
    esac
fi

docker run --rm "$image" girls First

# The formats Imager reads the images of the girls in, and HTTPS they are fetched over: their libraries
# are in the image.
docker run --rm --entrypoint perl "$image" -MImager -MHTTP::Tiny -e '
    my @missing = grep { !$Imager::formats{$_} } qw(png jpeg gif);
    die "Imager cannot read: @missing\n" if @missing;
    my ($ssl, $why) = HTTP::Tiny->can_ssl;
    die "no HTTPS: $why" unless $ssl;
    print "Imager reads png jpeg gif, and HTTPS is there\n";
'

# The cache of the images, on a new volume: the user of the image writes to it.
volume="precure-check-$$"
trap 'docker volume rm -f "$volume" >/dev/null' EXIT
docker run --rm -v "$volume:/home/precure/.cache" --entrypoint sh "$image" \
    -c 'touch ~/.cache/acme-prettycure/check && echo "the cache is writable"'
