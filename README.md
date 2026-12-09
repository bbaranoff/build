# build

Construire le banc GSM : **un module = un `.deb`**. Le paquet du PPA d'abord
([ppa:pl4ystore/ppa](https://launchpad.net/~pl4ystore/+archive/ubuntu/ppa), Ubuntu 24.04), les sources en secours.

Fait comme [armbian/build](https://github.com/armbian/build) : une commande, `compile.sh` ; un menu quand on ne
dit rien, `CLE=valeur` quand on dit tout ; `lib/`, `config/`, `userpatches/`, `output/`.

```sh
./compile.sh                                   # le menu (façon noyau), puis ce qu'il décrit
./compile.sh CIBLE=docker PROFIL=dsp MODULES=gprs,sms
./compile.sh docker-dsp                        # config/profils/config-docker-dsp.conf (ou userpatches/)
./compile.sh plan PROFIL=full                  # chaque module : le paquet qu'apt prendrait, son secours
./compile.sh liste                             # les modules et les profils
make menuconfig && make                        # les mêmes, sous leurs noms du noyau
```

| clé | valeurs | |
|---|---|---|
| `CIBLE` | `natif` `docker` `iso` `arm` | `lib/cibles/<cible>.sh` ; `docker`, `iso` et `arm` finissent tous par `CIBLE=natif` *dans* l'image |
| `PROFIL` | `aucun` `dsp` `grgsm` `full` `tmux` | `config/profils.conf` : un métapaquet du PPA (`operator-dsp`...) et les modules qu'il représente |
| `MODULES` | `a,b,c` ou `tous` | `config/modules.conf` |
| `MODE` | `auto` `deb` `source` | d'où vient chaque module, voir ci-dessous |

## Le paquet d'abord, les sources en secours

Pour chaque module, dans l'ordre de `config/modules.conf` (`lib/modules.sh`) :

1. **le `.deb`** : `apt install <paquet>`, seulement s'il vient du PPA, du dépôt d'Osmocom ou d'une construction
   locale (Ubuntu a un `gr-gsm` du même nom, non patché : il ne passe pas pour un module). Rien n'est compilé.
2. **le secours**, quand il n'y a pas de paquet pour cette machine (pas publié, autre architecture, Launchpad
   injoignable) ou qu'apt échoue : le dépôt du module est cloné (`github.com/bbaranoff/<module>`, ou les sources
   épinglées d'[osmo-ppa](https://github.com/bbaranoff/osmo-ppa)), `apt build-dep`, puis **le même `.deb`** est
   construit ici par `osmo-ppa/ppa.sh --binary` (la recette que Launchpad exécute) et installé. Sa version finit
   par `+local1` ; il reste dans `output/debs` et n'est pas reconstruit au passage suivant.

`MODE=deb` interdit le secours (un paquet absent est une erreur), `MODE=source` construit tout ici.
Les dépôts des modules logiques sont privés : le secours demande alors des identifiants git
(`gh auth setup-git`) ou `DEPOTS_URL=file:///chemin/vers/des/clones`.

Le bilan dit, module par module, par où il est passé : `output/logs/bilan.txt`
(dans une image : `/var/log/osmo-banc-build/bilan.txt`).

## Le sélecteur

`./compile.sh menu` (ou `make menuconfig`) : le menu du noyau (kconfiglib, `tools/kconfig`), sur un Kconfig
**généré** depuis `config/modules.conf` et `config/profils.conf` — cible, mode, profil, puis les modules par
groupe. Un module du profil choisi n'est pas une question : il y est. Le choix est écrit dans `.config`
(`CONFIG_MOD_GPRS=y`), que `./compile.sh` et `make` relisent. Ajouter un module au banc = une ligne dans
`config/modules.conf`.

## Les cibles

| cible | ce qu'elle fait | état (2026-12-09) |
|---|---|---|
| `natif` | cette machine : les dépôts apt, puis les modules | essayé dans un conteneur Ubuntu 24.04 : `MODE=source` pour `pbx` et `sound` (les deux sortes de secours), `.deb` `+local1` construits et installés |
| `docker` | `Dockerfile` : `ubuntu:24.04` + `compile.sh CIBLE=natif` ; `IMAGE=`, `ARCH=` | essayé : `PROFIL=dsp`, 8 paquets du PPA, rien de compilé (2 min). Le secours *dans* une image, les modules compilés (qosmo, c54x) par les sources et `ARCH=arm64` : pas essayés |
| `iso` | debootstrap noble, modules dans le chroot, casper, squashfs, GRUB | **écrit, pas encore exécuté** |
| `arm` | [armbian/build](https://github.com/armbian/build) avec un `customize-image.sh` qui lance `CIBLE=natif` dans l'image ; `BOARD=` | **écrit, pas encore exécuté** |

## Arbre

```
compile.sh            la commande
Dockerfile            l'image : les .deb, les sources en secours
Makefile              menuconfig, defconfig, plan, docker, iso, arm
config/modules.conf   les modules : paquet, secours, groupe du menu
config/profils.conf   les profils : métapaquet, modules
config/profils/       des constructions nommées (config-<nom>.conf)
lib/commun.sh         chemins, tables
lib/modules.sh        le paquet d'abord, les sources en secours
lib/menu.sh           le Kconfig généré, le .config
lib/cibles/           natif docker iso arm
userpatches/          ce qui est à vous (remplace config/)
output/               debs/ logs/ images/ src/   (jamais versionné)
tools/kconfig/        kconfiglib (le menu)
legacy/               l'ancien build d'osmo-operator, tel qu'il a été sorti (ac030f6) : la référence
                      tant que iso et arm n'ont pas tourné ; plus rien ne l'appelle
```

Le cœur du réseau n'est pas ici : c'est le module `operator` (paquet `osmo-banc-operator`).
