# The image to try the command `precure` with, without a Perl 5.44 of one's own (#47):
#
#   docker run --rm -it ghcr.io/kan/p5-acme-prettycure transform HeartCatch
#
# Built by the image jobs of .github/workflows/publish.yml from the source of the tag, after the upload
# to CPAN, from the root of the repository (`docker build -f docker/Dockerfile .`). The files it leaves
# out are in Dockerfile.dockerignore. The development container is the Dockerfile at the root.
#
# **The image is distroless (gcr.io/distroless/base-debian<N>), with the Perl of the build copied in**
# (#87). It has no shell, no apt and no coreutils: what Grype finds in an image of Debian (image-scan.yml)
# is mostly in those, which the command does not use. It has libc, libssl, zlib and the certificates; the
# other libraries Perl and the XS modules are linked to are copied in from the build
# (docker/runtime-libs.sh).
#
# **Both stages are on the same Debian (the codename of perl:<version>-slim-<codename>, and the number of
# distroless's debian<N>).** Perl and the XS modules are linked to the libc and the libraries of the
# build: on another Debian they could be of other versions, or not there. docker/runtime-libs.sh fails
# the build if they are not. scripts/check-perl-version.pl checks the Perl against the Dockerfile at the
# root.

# The image the command runs on. A stage of its own, so that the build reads the packages it has.
FROM gcr.io/distroless/base-debian13 AS distroless

# The build: the compiler and the headers that Imager, its plugins (JPEG, GIF, PNG) and Net::SSLeay are
# built with. The upgrade takes the fixes of Debian since the base images were made into the packages
# copied to the image (docker/runtime-libs.sh; the Grype scan of ci.yml fails on a fixed vulnerability of
# high or critical). The packages of distroless that perl:<version>-slim has not (the data of
# media-types and tzdata-legacy) are installed too, so that their fixes get there as well.
FROM perl:5.44-slim-trixie AS build

RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        gcc libc6-dev make libjpeg-dev libgif-dev libpng-dev libssl-dev zlib1g-dev ca-certificates \
        media-types tzdata-legacy \
    && rm -rf /var/lib/apt/lists/*

# What the module needs and recommends (the JPEG and GIF plugins of Imager) first, from cpanfile alone:
# a change of the source does not build them again. The tests are not run here: publish.yml has run
# those of the module on the same commit before the upload.
COPY cpanfile /tmp/src/
RUN cpanm --quiet --notest --with-recommends --installdeps /tmp/src

# The libraries the image does not have, with their packages (docker/runtime-libs.sh), in /runtime. Here,
# before the source: the module is of pure Perl, and links no library its prerequisites do not.
COPY --from=distroless /var/lib/dpkg/status.d /tmp/distroless/status.d
COPY --from=distroless /usr/lib/os-release /tmp/distroless/os-release
COPY docker/runtime-libs.sh /tmp/
RUN /tmp/runtime-libs.sh /tmp/distroless /runtime

# The user of the image (there is no useradd in distroless): precure, of the uid and the home of the
# image before #87, so that a volume of the cache made then (precure-cache) is still hers. Her cache of
# the images, ~/.cache/acme-prettycure, is made here, so that a new volume there
# (docker run -v precure-cache:/home/precure/.cache) takes it with its owner, and keeps it between runs.
COPY --from=distroless /etc/passwd /etc/group /runtime/etc/
RUN echo 'precure:x:1000:1000:precure:/home/precure:/sbin/nologin' >>/runtime/etc/passwd \
    && echo 'precure:x:1000:' >>/runtime/etc/group \
    && mkdir -p /runtime/home/precure/.cache/acme-prettycure \
    && chown -R 1000:1000 /runtime/home/precure

COPY . /tmp/src
RUN cpanm --quiet --notest /tmp/src

# The image: Perl, the modules and the command of the build, the libraries they are linked to, and the user.
FROM distroless

LABEL org.opencontainers.image.source="https://github.com/kan/p5-acme-prettycure" \
      org.opencontainers.image.description="Acme::PrettyCure: the command precure, on Perl 5.44" \
      org.opencontainers.image.licenses="Artistic-1.0-Perl OR GPL-1.0-or-later"

COPY --from=build /runtime /

# Perl (the binary, and its libraries and libperl.so under lib/perl5), the modules and the command. The
# command runs /usr/local/bin/perl by its #! line.
COPY --from=build /usr/local/bin/perl /usr/local/bin/perl
COPY --from=build /usr/local/lib/perl5 /usr/local/lib/perl5
COPY --from=build /usr/local/bin/precure /usr/local/bin/precure

# Not as root.
USER precure
WORKDIR /home/precure

ENTRYPOINT ["precure"]
CMD ["help"]
