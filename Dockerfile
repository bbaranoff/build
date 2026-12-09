# syntax=docker/dockerfile:1
# Dockerfile - the GSM bench as packages. One module = one .deb:
#   1. the .deb of ppa:pl4ystore/ppa (Launchpad) and of Osmocom's repository - nothing compiled;
#   2. the rescue, per module, only when there is no package for this image (not published, another
#      architecture, Launchpad unreachable): its repository is cloned (github.com/bbaranoff/<module>,
#      or the pinned sources of osmo-ppa) and the SAME .deb is built here, then installed.
# The logic is not here: it is compile.sh CIBLE=natif, the command a host, an ISO and an SD image run.
#
#   ./compile.sh CIBLE=docker PROFIL=dsp MODULES=gprs,sms        (or: ./compile.sh, the menu)
#   docker build --target banc --build-arg PROFIL=full --build-arg MODE=deb -t osmo-banc .   (--target: the last stage is debs)
FROM ubuntu:24.04 AS banc
ARG PROFIL=dsp
ARG MODULES=
ARG MODE=auto
ARG PPA_ID=ppa:pl4ystore/ppa
ARG DEPOTS_URL=https://github.com/bbaranoff
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8

# what the PPA needs to be added; the rescue installs its own tools only if it is used
RUN apt-get update -q \
 && apt-get install -y -q --no-install-recommends ca-certificates curl gnupg software-properties-common \
 && rm -rf /var/lib/apt/lists/*

# the builder, outside /opt/GSM/build: that path belongs to the package osmo-banc-build
COPY compile.sh /usr/local/src/osmo-banc-build/compile.sh
COPY lib        /usr/local/src/osmo-banc-build/lib
COPY config     /usr/local/src/osmo-banc-build/config
COPY userpatches /usr/local/src/osmo-banc-build/userpatches

# the modules. output/debs of the context: .deb already built by an earlier rescue (bind, read-only,
# copied in: nothing of it stays in the image). The apt archives are a BuildKit cache.
RUN --mount=type=bind,source=output,target=/mnt/sortie \
    --mount=type=cache,id=osmo-banc-apt,target=/var/cache/apt/archives,sharing=locked \
    set -e; S=/var/tmp/osmo-banc; mkdir -p "$S/debs"; \
    cp /mnt/sortie/debs/*.deb "$S/debs/" 2>/dev/null || true; \
    rc=0; SORTIE="$S" /usr/local/src/osmo-banc-build/compile.sh CIBLE=natif \
        "PROFIL=$PROFIL" "MODULES=$MODULES" "MODE=$MODE" "PPA_ID=$PPA_ID" "DEPOTS_URL=$DEPOTS_URL" || rc=$?; \
    mkdir -p /var/log/osmo-banc-build /var/cache/osmo-banc-debs; \
    cp -r "$S/logs/." /var/log/osmo-banc-build/ 2>/dev/null || true; \
    cp "$S"/debs/*+local*.deb /var/cache/osmo-banc-debs/ 2>/dev/null || true; \
    rm -rf "$S" /var/lib/apt/lists/*; exit $rc

WORKDIR /root
CMD ["/bin/bash"]

# the .deb the rescue built in this image, alone:  docker build --target debs --output output/debs .
FROM scratch AS debs
COPY --from=banc /var/cache/osmo-banc-debs/ /
