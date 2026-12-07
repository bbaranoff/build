# build

The ways to build the bench: ISO, Docker, Armbian, Kconfig, native install.

A **logical module** of the GSM bench ([osmo-operator](https://github.com/bbaranoff/osmo-operator)), taken out of it for the
migration to independent modules ([osmo-ppa/operator-full/MIGRATION.md](https://github.com/bbaranoff/osmo-ppa/blob/main/operator-full/MIGRATION.md)).
One module per function of the bench; each configuration and each script lives in the module of its function.

Made of: live-build, BuildKit, Armbian, Kconfig.

## State

**First step of the split: the files, as they are.** Copied unchanged from osmo-operator at commit `ac030f6`
(2026-12-04), at the same paths. Nothing is rewired yet: the scripts still expect the osmo-operator tree
(`/opt/GSM/osmo-operator`, its `lib/`, its `configs/`), there is no `debian/` and no package. osmo-operator itself
is untouched and remains the reference until the module is packaged and in `osmo-operator-full`.

To do: paths and dependencies on the other modules, `debian/` (arch all, `/opt/GSM/build`), `make deb`, the PPA.

**`dot-github/` is osmo-operator's `.github/`, renamed on purpose:** under its real name the workflows (ISO, Docker
images, releases) would run in this repository at every push. Rename it back when the module is ready to build.

## Files (208)

| file | from osmo-operator |
|---|---|
| `.cache/freecalypso/.gitkeep` | same path |
| `.deb-cache/.keep` | same path |
| `.essai` | same path |
| `dot-github/actions/docker-disk/action.yml` | `.github/actions/docker-disk/action.yml` |
| `dot-github/composants-notes.py` | `.github/composants-notes.py` |
| `dot-github/iso-smoke-test.sh` | `.github/iso-smoke-test.sh` |
| `dot-github/release-notes-arm64.md` | `.github/release-notes-arm64.md` |
| `dot-github/release-notes.md` | `.github/release-notes.md` |
| `dot-github/release-section.sh` | `.github/release-section.sh` |
| `dot-github/sommes-release.sh` | `.github/sommes-release.sh` |
| `dot-github/workflows/build-arm.yml` | `.github/workflows/build-arm.yml` |
| `dot-github/workflows/build-iso.yml` | `.github/workflows/build-iso.yml` |
| `dot-github/workflows/build-pmos-image.yml` | `.github/workflows/build-pmos-image.yml` |
| `dot-github/workflows/build-secours.yml` | `.github/workflows/build-secours.yml` |
| `dot-github/workflows/docker-arm.yml` | `.github/workflows/docker-arm.yml` |
| `dot-github/workflows/docker-fast.yml` | `.github/workflows/docker-fast.yml` |
| `dot-github/workflows/docker.yml` | `.github/workflows/docker.yml` |
| `dot-github/workflows/ghcr-cleanup.yml` | `.github/workflows/ghcr-cleanup.yml` |
| `dot-github/workflows/publish-fast-debs.yml` | `.github/workflows/publish-fast-debs.yml` |
| `dot-github/workflows/release-v0.2-2.yml` | `.github/workflows/release-v0.2-2.yml` |
| `.gitignore` | same path |
| `Dockerfile` | same path |
| `Dockerfile.lite` | same path |
| `Dockerfile.run` | same path |
| `Kconfig` | same path |
| `Makefile` | same path |
| `armbian/build-armbian.sh` | same path |
| `armbian/userpatches/customize-image.sh` | same path |
| `build-iso.sh` | same path |
| `build.sh` | same path |
| `compose.sh` | same path |
| `compose.yaml` | same path |
| `data/desktop/osmo-install.desktop` | same path |
| `data/desktop/osmo-iso.desktop` | same path |
| `data/osmo-iso.svg` | same path |
| `defconfigs/c54x_exe_defconfig` | same path |
| `defconfigs/debs_defconfig` | same path |
| `defconfigs/defconfig` | same path |
| `defconfigs/docker_arm64_defconfig` | same path |
| `defconfigs/docker_defconfig` | same path |
| `defconfigs/docker_fast_defconfig` | same path |
| `defconfigs/docker_mini_defconfig` | same path |
| `defconfigs/iso_defconfig` | same path |
| `defconfigs/iso_desktop_defconfig` | same path |
| `defconfigs/iso_interstp_defconfig` | same path |
| `defconfigs/iso_lite_defconfig` | same path |
| `defconfigs/iso_operator_defconfig` | same path |
| `defconfigs/native_defconfig` | same path |
| `defconfigs/release_defconfig` | same path |
| `defconfigs/sd_arm64_defconfig` | same path |
| `doc/FONCTIONS-ISO.md` | same path |
| `doc/README-arm.md` | same path |
| `doc/README-docker.md` | same path |
| `doc/README-iso.md` | same path |
| `doc/README-native.md` | same path |
| `doc/install-from-scratch.en-notes.md` | same path |
| `doc/install-from-scratch.en.md` | same path |
| `doc/install-from-scratch.md` | same path |
| `docker-bake.hcl` | same path |
| `install.sh` | same path |
| `install_modules/00-prereqs.sh` | same path |
| `install_modules/10-deps.sh` | same path |
| `install_modules/20-user.sh` | same path |
| `install_modules/30-sources.sh` | same path |
| `install_modules/40-patches.sh` | same path |
| `install_modules/50-build.sh` | same path |
| `install_modules/60-binaires.sh` | same path |
| `install_modules/70-configs.sh` | same path |
| `install_modules/80-bureau.sh` | same path |
| `install_modules/90-verify.sh` | same path |
| `install_modules/_lib/inst.sh` | same path |
| `iso_modules/00-options.sh` | same path |
| `iso_modules/10-clavier.sh` | same path |
| `iso_modules/20-hote.sh` | same path |
| `iso_modules/20-stockage-docker.sh` | same path |
| `iso_modules/20-swap.sh` | same path |
| `iso_modules/21-docker-build.sh` | same path |
| `iso_modules/22-wan-table.sh` | same path |
| `iso_modules/30-image-configs.sh` | same path |
| `iso_modules/31-image-source.sh` | same path |
| `iso_modules/40-rootfs.sh` | same path |
| `iso_modules/41-socle.sh` | same path |
| `iso_modules/50-injection-image.sh` | same path |
| `iso_modules/51-depot.sh` | same path |
| `iso_modules/52-qemu.sh` | same path |
| `iso_modules/60-dashboard.sh` | same path |
| `iso_modules/70-scripts.sh` | same path |
| `iso_modules/71-debs-banc.sh` | same path |
| `iso_modules/80-chroot.d/00-outils.sh` | same path |
| `iso_modules/80-chroot.d/10-apt-base.sh` | same path |
| `iso_modules/80-chroot.d/20-depots-externes.sh` | same path |
| `iso_modules/80-chroot.d/30-paquets.sh` | same path |
| `iso_modules/80-chroot.d/35-gcc.sh` | same path |
| `iso_modules/80-chroot.d/40-sim.sh` | same path |
| `iso_modules/80-chroot.d/45-gnuradio.sh` | same path |
| `iso_modules/80-chroot.d/50-venv.sh` | same path |
| `iso_modules/80-chroot.d/55-node-web.sh` | same path |
| `iso_modules/80-chroot.d/60-bureau.sh` | same path |
| `iso_modules/80-chroot.d/61-calamares.sh` | same path |
| `iso_modules/80-chroot.d/62-firefox.sh` | same path |
| `iso_modules/80-chroot.d/63-session.sh` | same path |
| `iso_modules/80-chroot.d/64-apparence.sh` | same path |
| `iso_modules/80-chroot.d/65-extras.sh` | same path |
| `iso_modules/80-chroot.d/90-finitions.sh` | same path |
| `iso_modules/80-chroot.sh` | same path |
| `iso_modules/80-ttcn.sh` | same path |
| `iso_modules/81-cloture-systeme.sh` | same path |
| `iso_modules/82-services.sh` | same path |
| `iso_modules/83-espace-ram.sh` | same path |
| `iso_modules/84-comptes.sh` | same path |
| `iso_modules/84-mode-user.sh` | same path |
| `iso_modules/86-finitions.sh` | same path |
| `iso_modules/87-lite.sh` | same path |
| `iso_modules/89-apt-release.sh` | same path |
| `iso_modules/89-home-chiffre.sh` | same path |
| `iso_modules/90-iso.sh` | same path |
| `iso_modules/91-secure-boot.sh` | same path |
| `iso_modules/99-fin.sh` | same path |
| `iso_modules/components.conf` | same path |
| `iso_modules/keys/README` | same path |
| `iso_modules/keys/armbian.asc` | same path |
| `iso_modules/keys/mongodb-server-8.0.asc` | same path |
| `iso_modules/keys/nodesource.asc` | same path |
| `iso_modules/keys/osmocom.asc` | same path |
| `iso_modules/keys/packages.mozilla.org.asc` | same path |
| `kconfig/Kconfig.advanced` | same path |
| `kconfig/Kconfig.c54x` | same path |
| `kconfig/Kconfig.debs` | same path |
| `kconfig/Kconfig.docker` | same path |
| `kconfig/Kconfig.include` | same path |
| `kconfig/Kconfig.iso` | same path |
| `kconfig/Kconfig.native` | same path |
| `kconfig/Kconfig.paths` | same path |
| `kconfig/gen-features.sh` | same path |
| `kconfig/gen-params.sh` | same path |
| `kconfig/start/Kconfig` | same path |
| `kconfig/start/gen-start.sh` | same path |
| `launch/start-docker.sh` | same path |
| `launch/start-nitb.sh` | same path |
| `network/set_ip_vm.sh` | same path |
| `network/setup-docker-lan-route.sh` | same path |
| `packaging/.gitignore` | same path |
| `packaging/apt-fast-install.sh` | same path |
| `packaging/apt-mirror.sh` | same path |
| `packaging/build-debs.sh` | same path |
| `packaging/docker-storage.sh` | same path |
| `packaging/osmo-deb-rentrer.sh` | same path |
| `packaging/osmo-deb.sh` | same path |
| `packaging/osmo-obs-packages.list` | same path |
| `packaging/osmo-refs.sh` | same path |
| `scripts/entrypoint.sh` | same path |
| `tools/features.conf` | same path |
| `tools/features.sh` | same path |
| `tools/kconfig/LICENSE.kconfiglib` | same path |
| `tools/kconfig/alldefconfig.py` | same path |
| `tools/kconfig/allnoconfig.py` | same path |
| `tools/kconfig/allyesconfig.py` | same path |
| `tools/kconfig/defconfig.py` | same path |
| `tools/kconfig/guiconfig.py` | same path |
| `tools/kconfig/kconfiglib.py` | same path |
| `tools/kconfig/linux/Makefile` | same path |
| `tools/kconfig/linux/conf.c` | same path |
| `tools/kconfig/linux/confdata.c` | same path |
| `tools/kconfig/linux/expr.c` | same path |
| `tools/kconfig/linux/expr.h` | same path |
| `tools/kconfig/linux/internal.h` | same path |
| `tools/kconfig/linux/lexer.l` | same path |
| `tools/kconfig/linux/lexer.lex.c` | same path |
| `tools/kconfig/linux/list.h` | same path |
| `tools/kconfig/linux/lkc.h` | same path |
| `tools/kconfig/linux/lkc_proto.h` | same path |
| `tools/kconfig/linux/lxdialog/BIG.FAT.WARNING` | same path |
| `tools/kconfig/linux/lxdialog/checklist.c` | same path |
| `tools/kconfig/linux/lxdialog/dialog.h` | same path |
| `tools/kconfig/linux/lxdialog/inputbox.c` | same path |
| `tools/kconfig/linux/lxdialog/menubox.c` | same path |
| `tools/kconfig/linux/lxdialog/textbox.c` | same path |
| `tools/kconfig/linux/lxdialog/util.c` | same path |
| `tools/kconfig/linux/lxdialog/yesno.c` | same path |
| `tools/kconfig/linux/mconf-cfg.sh` | same path |
| `tools/kconfig/linux/mconf.c` | same path |
| `tools/kconfig/linux/menu.c` | same path |
| `tools/kconfig/linux/mnconf-common.c` | same path |
| `tools/kconfig/linux/mnconf-common.h` | same path |
| `tools/kconfig/linux/nconf-cfg.sh` | same path |
| `tools/kconfig/linux/nconf.c` | same path |
| `tools/kconfig/linux/nconf.gui.c` | same path |
| `tools/kconfig/linux/nconf.h` | same path |
| `tools/kconfig/linux/parser.tab.c` | same path |
| `tools/kconfig/linux/parser.tab.h` | same path |
| `tools/kconfig/linux/parser.y` | same path |
| `tools/kconfig/linux/preprocess.c` | same path |
| `tools/kconfig/linux/symbol.c` | same path |
| `tools/kconfig/linux/util.c` | same path |
| `tools/kconfig/listnewconfig.py` | same path |
| `tools/kconfig/menuconfig.py` | same path |
| `tools/kconfig/oldconfig.py` | same path |
| `tools/kconfig/olddefconfig.py` | same path |
| `tools/kconfig/savedefconfig.py` | same path |
| `tools/kconfig/setconfig.py` | same path |
| `tools/kconfig/style` | same path |
| `tools/make-docker-image.sh` | same path |
| `tools/menuconfig.sh` | same path |
| `tools/osmo-iso-gtk.py` | same path |
| `tools/osmo-patches-apply.sh` | same path |
| `wiki/Build.md` | same path |
| `wiki/ISO.md` | same path |
| `wiki/compiler-le-banc.ipynb` | same path |

## Licence

GNU GPL version 3 or later, as osmo-operator (`LICENSE`).
