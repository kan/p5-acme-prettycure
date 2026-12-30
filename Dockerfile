# Development image: the official perl image with Caravan (https://caravan.cpanmin.us/), which installs the
# modules of cpanfile.snapshot. Used by docker-compose.yml (AGENTS.md, "テスト"); not part of the
# distribution (minil.toml excludes it).
#
# The Perl here is the one the module supports (the latest stable one). scripts/check-perl-version.pl
# checks that the other places that name it agree. It is of the full version (5.44.0, not 5.44), so that
# Dependabot opens a pull request for each maintenance release too: the Perl that docker/Dockerfile
# builds has to move with it.
FROM perl:5.44.0

# The uid and gid of the host user, so that the volume of the home and the files minil build writes are
# owned by the host user. docker-compose.yml passes the same values.
ARG UID=1000
ARG GID=1000

# The version of Caravan, and the SHA-256 of its archives for Linux: those of SHA256SUMS of the release
# (https://github.com/miyagawa/caravan/releases). Moved by hand, with CARAVAN_VERSION of ci.yml
# (scripts/check-perl-version.pl checks it): Dependabot does not read them.
ARG CARAVAN_VERSION=1.0.2
ARG CARAVAN_SHA256_X86_64=08fec5486810ad2d7f6e7af17479fac5981c66fec8e9f6d31477eccf88db8b83
ARG CARAVAN_SHA256_AARCH64=2df07bade73d5ae9d2915d582e2f0a74023398d4056aeda1a60382d1803a58b2

# giflib's headers: Imager builds its GIF support when they are there (the images of some girls are GIF).
# libjpeg-dev, for JPEG, is in the image already.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgif-dev \
    && rm -rf /var/lib/apt/lists/*

RUN case "$(uname -m)" in \
        x86_64) sha256="$CARAVAN_SHA256_X86_64" ;; \
        aarch64) sha256="$CARAVAN_SHA256_AARCH64" ;; \
        *) echo "no Caravan for $(uname -m)" >&2; exit 1 ;; \
    esac \
    && name="caravan-$(uname -m)-unknown-linux-musl" \
    && curl -fsSL -o /tmp/caravan.tar.gz \
        "https://github.com/miyagawa/caravan/releases/download/v${CARAVAN_VERSION}/${name}.tar.gz" \
    && echo "${sha256}  /tmp/caravan.tar.gz" | sha256sum -c - \
    && tar -xzf /tmp/caravan.tar.gz -C /usr/local/bin --strip-components=1 "${name}/caravan" \
    && rm /tmp/caravan.tar.gz

# The home of the user, where docker-compose.yml mounts a volume: a new volume takes its owner from here.
RUN mkdir -p /home/dev && chown "$UID:$GID" /home/dev
ENV HOME=/home/dev

WORKDIR /app
