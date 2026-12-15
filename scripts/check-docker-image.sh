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

# Every .so of the modules loads: the libraries it is linked to are in the image (docker/Dockerfile
# installs their packages by what scanelf finds; this is what would fail if one were missing). Loaded as they are, not by `require` of
# their modules, which would run what the modules do when loaded too. The image has no shell: the checks
# are in Perl.
docker run --rm --entrypoint perl "$image" -MFile::Find -MDynaLoader -e '
    my @so;
    find(sub { push @so, $File::Find::name if /\.so\z/ }, grep { -d } map {"$_/auto"} @INC);
    my @failed;
    for my $so (@so) {
        next if DynaLoader::dl_load_file($so, 0);
        warn DynaLoader::dl_error(), "\n";
        push @failed, $so;
    }
    die "the .so that do not load: @failed\n" if @failed;
    printf "%d .so of the modules load\n", scalar @so;
'

# The time zones are there: `now` is the girls on air today, in the zone of TZ (docker run -e TZ=...).
docker run --rm -e TZ=Asia/Tokyo --entrypoint perl "$image" -e '
    my $hour = (localtime 0)[2];
    die "TZ=Asia/Tokyo is not in effect: the hour of the epoch is $hour, not 9\n" unless $hour == 9;
    print "the time zones are there\n";
'

# The cache of the images, on a new volume: the user of the image writes to it.
volume="precure-check-$$"
trap 'docker volume rm -f "$volume" >/dev/null' EXIT
docker run --rm -v "$volume:/home/precure/.cache" --entrypoint perl "$image" -e '
    my $file = "$ENV{HOME}/.cache/acme-prettycure/check";
    open my $fh, ">", $file or die "cannot write $file: $!\n";
    close $fh or die "cannot write $file: $!\n";
    print "the cache is writable\n";
'
