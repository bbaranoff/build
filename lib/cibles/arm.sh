#!/bin/bash
# cible arm - an SD image by armbian/build: its userpatches/customize-image.sh runs our
# compile.sh CIBLE=natif inside the image (overlay), so the modules follow the same rule there.
# Most compiled modules have no arm64 .deb in the PPA: MODE=auto builds them in the image.
#   BOARD=rpi4b|orangepi5|...   ARMBIAN_BRANCH=current   ARMBIAN_REF=main   ARMBIAN_OPTS="..."
# NOT RUN YET on a machine (2026-12-09): to be tried.
cible_arm() {
    : "${BOARD:=rpi4b}"
    local a="$SORTIE/src/armbian-build" u
    command -v git >/dev/null || mourir "git manquant"
    mkdir -p "$SORTIE/src" "$SORTIE/images" "$SORTIE/debs"
    etape "arm : armbian/build (${ARMBIAN_REF:-main})"
    if [ -d "$a/.git" ]; then git -C "$a" pull -q --ff-only || dire "armbian/build : pull impossible, arbre garde"
    else git clone -q --depth 1 --branch "${ARMBIAN_REF:-main}" https://github.com/armbian/build "$a" || mourir "clone d'armbian/build impossible"; fi
    u="$a/userpatches"; rm -rf "$u/overlay/osmo-banc-build"; mkdir -p "$u/overlay/osmo-banc-build" "$u/overlay/osmo-banc-debs"
    tar -C "$SRC" --exclude=./output --exclude=./.git --exclude=./legacy -cf - . | tar -C "$u/overlay/osmo-banc-build" -xf -
    cp "$SORTIE"/debs/*.deb "$u/overlay/osmo-banc-debs/" 2>/dev/null || true
    cat > "$u/customize-image.sh" <<CUSTOM
#!/bin/bash
# written by build/lib/cibles/arm.sh - runs in the chroot of the image; /tmp/overlay = userpatches/overlay
set -e
mkdir -p /usr/local/src /var/tmp/osmo-banc/debs
cp -r /tmp/overlay/osmo-banc-build /usr/local/src/osmo-banc-build
cp /tmp/overlay/osmo-banc-debs/*.deb /var/tmp/osmo-banc/debs/ 2>/dev/null || true
apt-get update -q && apt-get install -y -q ca-certificates curl gnupg software-properties-common
rc=0
SORTIE=/var/tmp/osmo-banc /usr/local/src/osmo-banc-build/compile.sh CIBLE=natif \\
    "PROFIL=$PROFIL" "MODULES=$MODULES" "MODE=$MODE" "PPA_ID=$PPA_ID" "DEPOTS_URL=$DEPOTS_URL" || rc=\$?
mkdir -p /var/log/osmo-banc-build; cp -r /var/tmp/osmo-banc/logs/. /var/log/osmo-banc-build/ 2>/dev/null || true
cp /var/tmp/osmo-banc/debs/*+local*.deb /tmp/overlay/osmo-banc-debs/ 2>/dev/null || true
rm -rf /var/tmp/osmo-banc; exit \$rc
CUSTOM
    chmod +x "$u/customize-image.sh"
    etape "arm : image $BOARD (armbian/build compile.sh)"
    # shellcheck disable=SC2086
    ( cd "$a" && ./compile.sh build BOARD="$BOARD" BRANCH="${ARMBIAN_BRANCH:-current}" RELEASE="$SERIE" \
        BUILD_MINIMAL=yes BUILD_DESKTOP=no KERNEL_CONFIGURE=no ${ARMBIAN_OPTS:-} ) || mourir "armbian/build en echec"
    cp "$u"/overlay/osmo-banc-debs/*+local*.deb "$SORTIE/debs/" 2>/dev/null || true
    cp "$a"/output/images/*.img* "$SORTIE/images/" 2>/dev/null || true
    dire "images : $SORTIE/images/"; ls -1 "$SORTIE/images/" | sed 's/^/  /'
}
