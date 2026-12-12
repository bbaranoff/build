#!/bin/bash
# cible iso - a live ISO (amd64): debootstrap of Ubuntu noble, then compile.sh CIBLE=natif in the
# chroot (the same modules, the same rule: the .deb, the sources as a rescue), casper, squashfs, GRUB.
#   ISO_MIRROIR=http://archive.ubuntu.com/ubuntu   ISO_PAQUETS="..." (added to the live system)
#   ISO_NOM=osmo-banc
# The boot: Plymouth's « operator » theme (package osmo-banc-desktop). The installer: osmo-banc-calamares
# (its osmo-install, the box « Machine securisee » : osmo-banc-security), when MODULES brings them.
# NOT RUN YET on a machine (2026-12-09): written from the steps of legacy/build-iso.sh, to be tried.
cible_iso() {
    root_requis "CIBLE=iso"
    local t r iso d miroir="${ISO_MIRROIR:-http://archive.ubuntu.com/ubuntu}" nom="${ISO_NOM:-osmo-banc}"
    for t in debootstrap mksquashfs xorriso grub-mkrescue; do
        command -v "$t" >/dev/null || mourir "outil manquant : $t (apt install debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin mtools)"
    done
    r="$SORTIE/iso/rootfs"; iso="$SORTIE/iso/arbre"; mkdir -p "$SORTIE/images" "$SORTIE/logs" "$SORTIE/debs"
    # [2026-12-11] the path is GIVEN to the trap: it runs on exit, after this function has returned,
    # when the local r no longer exists (set -u: « r : variable sans liaison », nothing unmounted)
    _iso_demonter() { local x; for x in dev/pts dev proc sys; do mountpoint -q "$1/$x" && umount -l "$1/$x"; done; return 0; }
    trap "_iso_demonter '$r'" EXIT

    etape "iso : systeme de base (debootstrap $SERIE)"
    [ -x "$r/usr/bin/apt-get" ] || debootstrap --arch=amd64 "$SERIE" "$r" "$miroir" >"$SORTIE/logs/iso-debootstrap.log" 2>&1 \
        || mourir "debootstrap en echec ($SORTIE/logs/iso-debootstrap.log)"
    printf 'deb %s %s main restricted universe multiverse\ndeb %s %s-updates main restricted universe multiverse\ndeb http://security.ubuntu.com/ubuntu %s-security main restricted universe multiverse\n' \
        "$miroir" "$SERIE" "$miroir" "$SERIE" "$SERIE" > "$r/etc/apt/sources.list"
    cp /etc/resolv.conf "$r/etc/resolv.conf" 2>/dev/null || true
    for d in proc sys dev dev/pts; do mount --bind "/$d" "$r/$d"; done

    etape "iso : noyau, casper, de quoi ajouter le PPA"
    chroot "$r" env DEBIAN_FRONTEND=noninteractive sh -c "apt-get update -q && apt-get install -y -q \
        linux-image-generic casper systemd-sysv plymouth plymouth-label sudo network-manager ca-certificates curl gnupg software-properties-common ${ISO_PAQUETS:-}" \
        >"$SORTIE/logs/iso-base.log" 2>&1 || mourir "paquets de base de l'ISO en echec ($SORTIE/logs/iso-base.log)"

    etape "iso : les modules, dans le chroot (compile.sh CIBLE=natif)"
    rm -rf "$r/usr/local/src/osmo-banc-build"; mkdir -p "$r/usr/local/src/osmo-banc-build" "$r/var/tmp/osmo-banc/debs"
    tar -C "$SRC" --exclude=./output --exclude=./.git --exclude=./legacy -cf - . | tar -C "$r/usr/local/src/osmo-banc-build" -xf -
    cp "$SORTIE"/debs/*.deb "$r/var/tmp/osmo-banc/debs/" 2>/dev/null || true
    local rc=0
    chroot "$r" env SORTIE=/var/tmp/osmo-banc /usr/local/src/osmo-banc-build/compile.sh CIBLE=natif \
        "PROFIL=$PROFIL" "MODULES=$MODULES" "MODE=$MODE" "PPA_ID=$PPA_ID" "DEPOTS_URL=$DEPOTS_URL" || rc=1
    cp "$r"/var/tmp/osmo-banc/debs/*+local*.deb "$SORTIE/debs/" 2>/dev/null || true      # kept for the next run
    mkdir -p "$SORTIE/logs/iso-modules"; cp -r "$r/var/tmp/osmo-banc/logs/." "$SORTIE/logs/iso-modules/" 2>/dev/null || true
    rm -rf "$r/var/tmp/osmo-banc"
    [ "$rc" = 0 ] || { _iso_demonter "$r"; mourir "des modules n'ont pas pu etre installes dans l'ISO ($SORTIE/logs/iso-modules/bilan.txt)"; }

    etape "iso : le demarrage, theme Plymouth « operator »"
    # [2026-12-12] the package osmo-banc-desktop makes it the default (its postinst); the desktop
    # module's script only when the profile did not bring that package
    if chroot "$r" dpkg -s osmo-banc-desktop >/dev/null 2>&1; then
        dire "plymouth : operator (paquet osmo-banc-desktop)"
    else
        local bureau="$SORTIE/iso/desktop"; rm -rf "$bureau"
        git clone -q --depth 1 "${DEPOTS_URL:-https://github.com/bbaranoff}/desktop" "$bureau" || bureau=""
        if [ -n "$bureau" ] && [ -x "$bureau/tools/plymouth-operator-install.sh" ]; then
            "$bureau/tools/plymouth-operator-install.sh" --root "$r" >"$SORTIE/logs/iso-plymouth.log" 2>&1 \
                && dire "plymouth : operator" || dire "plymouth : theme operator non installe ($SORTIE/logs/iso-plymouth.log), celui d'Ubuntu reste"
        else
            dire "plymouth : module desktop introuvable, le theme d'Ubuntu reste"
        fi
    fi
    chroot "$r" apt-get clean
    _iso_demonter "$r"
    [ "$rc" = 0 ] || mourir "des modules n'ont pas pu etre installes dans l'ISO ($SORTIE/logs/iso-modules/bilan.txt)"

    etape "iso : squashfs, GRUB, image"
    # /boot stays in the squashfs: Calamares (osmo-banc-calamares) unpacks it onto the disk, the
    # installed system needs its kernel and initrd
    rm -rf "$iso"; mkdir -p "$iso/casper" "$iso/boot/grub"
    cp "$(ls -1 "$r"/boot/vmlinuz-* | sort -V | tail -1)" "$iso/casper/vmlinuz"
    cp "$(ls -1 "$r"/boot/initrd.img-* | sort -V | tail -1)" "$iso/casper/initrd"
    mksquashfs "$r" "$iso/casper/filesystem.squashfs" -noappend -comp xz >"$SORTIE/logs/iso-squashfs.log" 2>&1 || mourir "mksquashfs en echec"
    cat > "$iso/boot/grub/grub.cfg" <<GRUB
set timeout=5
menuentry "Banc GSM ($PROFIL) - live" { linux /casper/vmlinuz boot=casper quiet splash ---
 initrd /casper/initrd }
GRUB
    local f; f="$SORTIE/images/$nom-$PROFIL-$(date +%Y%m%d).iso"
    grub-mkrescue -o "$f" "$iso" >"$SORTIE/logs/iso-grub.log" 2>&1 || mourir "grub-mkrescue en echec ($SORTIE/logs/iso-grub.log)"
    dire "ISO : $f ($(du -h "$f" | cut -f1))"
}
