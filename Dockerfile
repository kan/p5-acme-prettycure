# Development image: the official perl image with cpm. Used by docker-compose.yml (AGENTS.md, "テスト");
# not part of the distribution (minil.toml excludes it).
#
# The Perl here is the one the module supports (the latest stable one). scripts/check-perl-version.pl
# checks that the other places that name it agree. It is of the full version (5.44.0, not 5.44), so that
# Dependabot opens a pull request for each maintenance release too: the Perl that docker/Dockerfile
# builds has to move with it.
FROM perl:5.44.0

# The uid and gid of the host user, so that local/ and the files minil build writes are owned by the
# host user. docker-compose.yml passes the same values.
ARG UID=1000
ARG GID=1000

# giflib's headers, for Imager::File::GIF (recommended by cpanfile; the images of some girls are GIF).
# libjpeg-dev, for Imager::File::JPEG, is in the image already.
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgif-dev \
    && rm -rf /var/lib/apt/lists/*

RUN cpanm --quiet --notest App::cpm \
    && mkdir -p /app/local/.home \
    && chown -R "$UID:$GID" /app/local

# The commands cpm installs into the named volume (minil, perltidy and so on) come first; the image's
# own PATH stays after them.
ENV PATH=/app/local/bin:$PATH

WORKDIR /app
