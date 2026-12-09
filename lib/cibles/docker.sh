#!/bin/bash
# cible docker - an image: ./Dockerfile runs compile.sh CIBLE=natif inside ubuntu:24.04.
#   IMAGE=osmo-banc:latest   ARCH=amd64|arm64 (another one than the host: buildx + qemu-user-static)
#   DOCKER_OPTS="--no-cache"
# output/debs of the host is given to the build (context): what a run built here is not built again.
cible_docker() {
    command -v docker >/dev/null || mourir "docker manquant"
    : "${IMAGE:=osmo-banc:latest}"
    local opts=(); [ -n "${ARCH:-}" ] && opts+=(--platform "linux/$ARCH")
    mkdir -p "$SORTIE/debs" "$SORTIE/logs"
    # shellcheck disable=SC2086
    DOCKER_BUILDKIT=1 docker build "${opts[@]}" ${DOCKER_OPTS:-} \
        --build-arg "PROFIL=$PROFIL" --build-arg "MODULES=$MODULES" --build-arg "MODE=$MODE" \
        --build-arg "DEPOTS_URL=$DEPOTS_URL" --build-arg "PPA_ID=$PPA_ID" \
        --target banc -t "$IMAGE" -f "$SRC/Dockerfile" "$SRC" 2>&1 | tee "$SORTIE/logs/docker.log"
    [ "${PIPESTATUS[0]}" = 0 ] || mourir "docker build en echec ($SORTIE/logs/docker.log)"
    dire "image : $IMAGE   (docker run --rm -it $IMAGE ; le bilan : docker run --rm $IMAGE cat /var/log/osmo-banc-build/bilan.txt)"
}
