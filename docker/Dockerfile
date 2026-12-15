# The image to try the command `precure` with, without a Perl 5.44 of one's own (#47):
#
#   docker run --rm -it ghcr.io/kan/p5-acme-prettycure transform HeartCatch
#
# Built by the image jobs of .github/workflows/publish.yml from the source of the tag, after the upload
# to CPAN, from the root of the repository (`docker build -f docker/Dockerfile .`). The files it leaves
# out are in Dockerfile.dockerignore. The development container is the Dockerfile at the root.
#
# **The image is scratch, with only the Alpine packages Perl and the XS modules are linked to** (musl,
# OpenSSL, zlib, the libraries of the images), the certificates and the time zones, installed with apk
# into an empty root, with the record of apk: Grype reads the packages from there (image-scan.yml). It has
# no shell, no apk and no BusyBox, which the command does not use. Perl is built from its source here:
# there is no image of Perl on Alpine.
#
# **The build and the image are on the same Alpine** (both are made from the stage alpine below): Perl
# and the XS modules are linked to the libraries of the build.

FROM alpine:3.25 AS alpine

# The build: Perl, from the source of CPAN, and the module, with the compiler and the headers that
# Imager, its plugins (JPEG, GIF, PNG) and Net::SSLeay are built with. The version of Perl and its
# SHA-256 are those of https://www.cpan.org/src/5.0/; scripts/check-perl-version.pl checks the version
# against the FROM line of the Dockerfile at the root, which Dependabot moves. Net::SSLeay finds OpenSSL by
# the command openssl. GNU wget is for cpanm, which cannot fetch with that of BusyBox; scanelf
# (pax-utils) lists the libraries the build is linked to. cpanm is App::cpanminus of CPAN, of the version
# and the SHA-256 of https://metacpan.org/dist/App-cpanminus. A command of a pipe that fails fails the
# RUN (pipefail).
FROM alpine AS build

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

ARG PERL_VERSION=5.44.0
ARG PERL_SHA256=3b855066b92491cb40e86affb1ca57d1a388aa43e51b91c7806a32c2f65f96c3
ARG CPANM_VERSION=1.7049
ARG CPANM_SHA256=b9ffb88e62a06aa91bd7d5a28ef6bdbb942608aea90e3969aa29b33640035214

RUN apk upgrade --no-cache \
    && apk add --no-cache build-base wget ca-certificates openssl pax-utils \
        libjpeg-turbo-dev giflib-dev libpng-dev openssl-dev zlib-dev

RUN wget -qO /tmp/perl.tar.gz "https://www.cpan.org/src/5.0/perl-${PERL_VERSION}.tar.gz" \
    && echo "${PERL_SHA256}  /tmp/perl.tar.gz" | sha256sum -c - \
    && mkdir /tmp/perl \
    && tar -xzf /tmp/perl.tar.gz -C /tmp/perl --strip-components=1 \
    && cd /tmp/perl \
    && ./Configure -des -Dprefix=/usr/local -Dman1dir=none -Dman3dir=none \
    && make -j"$(nproc)" \
    && make install

RUN wget -qO /tmp/cpanm.tar.gz \
        "https://cpan.metacpan.org/authors/id/M/MI/MIYAGAWA/App-cpanminus-${CPANM_VERSION}.tar.gz" \
    && echo "${CPANM_SHA256}  /tmp/cpanm.tar.gz" | sha256sum -c - \
    && mkdir /tmp/cpanm \
    && tar -xzf /tmp/cpanm.tar.gz -C /tmp/cpanm --strip-components=1 \
    && perl /tmp/cpanm/bin/cpanm --quiet --notest /tmp/cpanm

# What the module needs and recommends (the JPEG and GIF plugins of Imager) first, from cpanfile alone:
# a change of the source does not build them again. The tests are not run here: publish.yml has run
# those of the module on the same commit before the upload.
COPY cpanfile /tmp/src/
RUN cpanm --quiet --notest --with-recommends --installdeps /tmp/src

COPY . /tmp/src
RUN cpanm --quiet --notest /tmp/src

# The libraries Perl and the modules are linked to, as so:<name> for apk, which installs the package that
# has each. The list has musl at least (Perl is linked to it): one without is of a scanelf that failed.
RUN scanelf --recursive --needed --nobanner --format '%n#F' /usr/local \
    | tr ',' '\n' | sed -n 's/^\(..*\)$/so:\1/p' | sort -u >/tmp/needed \
    && cat /tmp/needed \
    && grep -q '^so:libc\.musl-' /tmp/needed

# The root of the image: the packages of those libraries, the certificates, the time zones and the
# os-release (alpine-release; Grype knows the packages as of this Alpine by it), installed by apk with
# their dependencies and their record (lib/apk/db).
#
# The user of the image: precure, of the uid and the home of the images before, so that a volume of the
# cache made then (precure-cache) is still hers. Her cache of the images, ~/.cache/acme-prettycure, is
# made here, so that a new volume there (docker run -v precure-cache:/home/precure/.cache) takes it with
# its owner, and keeps it between runs.
FROM alpine AS root

COPY --from=build /tmp/needed /tmp/needed
RUN apk add --no-cache --initdb --root /root-fs \
        --keys-dir /etc/apk/keys --repositories-file /etc/apk/repositories \
        $(cat /tmp/needed) ca-certificates-bundle tzdata alpine-release \
    && mkdir -p /root-fs/tmp /root-fs/home/precure/.cache/acme-prettycure \
    && printf 'root:x:0:0:root:/root:/sbin/nologin\nprecure:x:1000:1000:precure:/home/precure:/sbin/nologin\n' \
        >/root-fs/etc/passwd \
    && printf 'root:x:0:\nprecure:x:1000:\n' >/root-fs/etc/group \
    && chmod 1777 /root-fs/tmp \
    && chown -R 1000:1000 /root-fs/home/precure

# The image: the root, and Perl (the binary, and its library under lib/perl5), the modules and the
# command of the build; not cpanm. The command runs /usr/local/bin/perl by its #! line.
FROM scratch

LABEL org.opencontainers.image.source="https://github.com/kan/p5-acme-prettycure" \
      org.opencontainers.image.description="Acme::PrettyCure: the command precure, on Perl 5.44" \
      org.opencontainers.image.licenses="Artistic-1.0-Perl OR GPL-1.0-or-later"

COPY --from=root /root-fs /
COPY --from=build /usr/local/bin/perl /usr/local/bin/perl
COPY --from=build /usr/local/lib/perl5 /usr/local/lib/perl5
COPY --from=build /usr/local/bin/precure /usr/local/bin/precure

# Not as root.
USER precure
WORKDIR /home/precure

ENTRYPOINT ["precure"]
CMD ["help"]
