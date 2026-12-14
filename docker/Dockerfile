# The image to try the command `precure` with, without a Perl 5.44 of one's own (#47):
#
#   docker run --rm -it ghcr.io/kan/p5-acme-prettycure transform HeartCatch
#
# Built by the image jobs of .github/workflows/publish.yml from the source of the tag, after the upload
# to CPAN, from the root of the repository (`docker build -f docker/Dockerfile .`). The files it leaves
# out are in Dockerfile.dockerignore. The development container is the Dockerfile at the root.
#
# **The image is a plain debian:<codename>-slim, with the Perl of the build copied in.** perl:<version>-slim
# keeps what Perl was built and cpanm is run with (curl, the headers of libc, make), which the command
# does not use: about half of what Grype finds in an image on it (image-scan.yml), and most of the
# critical ones, are in those.
#
# **Both stages are on the same Debian (the codename of perl:<version>-slim-<codename>).** Perl and the
# XS modules are linked to the libc and the libraries of the build: on another Debian they could be of
# other versions, or not there. scripts/check-perl-version.pl checks every FROM line: the Perl against
# the Dockerfile at the root, and the codenames against each other.

# The build: the compiler and the headers that Imager, its plugins (JPEG, GIF, PNG) and Net::SSLeay are
# built with.
FROM perl:5.44-slim-trixie AS build

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        gcc libc6-dev make libjpeg-dev libgif-dev libpng-dev libssl-dev zlib1g-dev ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# What the module needs and recommends (the JPEG and GIF plugins of Imager) first, from cpanfile alone:
# a change of the source does not build them again. The tests are not run here: publish.yml has run
# those of the module on the same commit before the upload.
COPY cpanfile /tmp/src/
RUN cpanm --quiet --notest --with-recommends --installdeps /tmp/src
COPY . /tmp/src
RUN cpanm --quiet --notest /tmp/src

# The image: Perl, the modules and the command of the build, and the libraries they are linked to,
# without the compiler and the headers.
FROM debian:trixie-slim

LABEL org.opencontainers.image.source="https://github.com/kan/p5-acme-prettycure" \
      org.opencontainers.image.description="Acme::PrettyCure: the command precure, on Perl 5.44" \
      org.opencontainers.image.licenses="Artistic-1.0-Perl OR GPL-1.0-or-later"

# The fixes of Debian since the base image was made (upgrade: the Grype scan of ci.yml fails on a fixed
# vulnerability of high or critical), the libraries of Imager's formats (JPEG, GIF, PNG) and of HTTPS,
# and the certificates (the images are fetched from the official sites).
RUN apt-get update \
    && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        libjpeg62-turbo libgif7 libpng16-16t64 libssl3t64 zlib1g ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Perl (the binary, and its libraries and libperl.so under lib/perl5), the modules and the command.
# /usr/bin/perl is Debian's own perl-base (its dpkg needs it), not this one: /usr/local/bin is first in
# the PATH, and the command runs /usr/local/bin/perl by its #! line.
COPY --from=build /usr/local/bin/perl /usr/local/bin/perl
COPY --from=build /usr/local/lib/perl5 /usr/local/lib/perl5
COPY --from=build /usr/local/bin/precure /usr/local/bin/precure

# Not as root. The cache of the images is ~/.cache/acme-prettycure: made here, so that a new volume there
# (docker run -v precure-cache:/home/precure/.cache) takes it with its owner, and keeps it between runs.
RUN useradd --create-home precure
USER precure
WORKDIR /home/precure
RUN mkdir -p /home/precure/.cache/acme-prettycure

ENTRYPOINT ["precure"]
CMD ["help"]
