#!/bin/bash
# compile.sh - build the GSM bench, the way armbian/build is driven: one command, a menu
# when nothing is said, CLE=valeur when everything is.
#
#   ./compile.sh                          the menu (kernel style), then the build it describes
#   ./compile.sh menu                     the menu only: writes .config
#   ./compile.sh CIBLE=docker PROFIL=dsp MODULES=gprs,sms       no menu, no question
#   ./compile.sh <nom> [CLE=valeur...]    userpatches/config-<nom>.conf, or config/profils/
#   ./compile.sh plan [CLE=valeur...]     each module: the package apt would take, its rescue
#   ./compile.sh liste                    the modules and the profiles
#
#   CIBLE    natif | docker | iso | arm          (lib/cibles/<cible>.sh)
#   PROFIL   aucun | dsp | grgsm | full | tmux   (config/profils.conf: a metapackage of the PPA)
#   MODULES  a,b,c | tous                        (config/modules.conf: one module = one .deb)
#   MODE     auto | deb | source     auto: the .deb of ppa:pl4ystore/ppa, and when there is none
#                                    the same .deb built here from the sources (the rescue)
#   IMAGE (docker)   BOARD (arm)   ARCH   SORTIE=output   DEPOTS_URL=https://github.com/bbaranoff
#
# Tables: config/*.conf; a file of the same name in userpatches/ replaces it.
# What is built here: output/debs (kept from one run to the next), output/logs, output/images.
SRC="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
. "$SRC/lib/commun.sh"; . "$SRC/lib/menu.sh"; . "$SRC/lib/modules.sh"
charger_tables

COMMANDE=""; DONNE=0
for a in "$@"; do
    case "$a" in
        -h|--help|aide) sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        [A-Z]*=*) k="${a%%=*}"; [[ "$k" =~ ^[A-Z_]+$ ]] || mourir "cle invalide : $k"
                  printf -v "$k" '%s' "${a#*=}"; export "$k"; DONNE=1 ;;
        menu|menuconfig|plan|liste) COMMANDE="$a" ;;
        natif|docker|iso|arm) CIBLE="$a"; DONNE=1 ;;
        *)  f=""; for d in "$SRC/userpatches" "$SRC/config/profils"; do [ -f "$d/config-$a.conf" ] && { f="$d/config-$a.conf"; break; }; done
            [ -n "$f" ] || mourir "« $a » : ni commande, ni cible, ni userpatches/config-$a.conf (--help)"
            # shellcheck disable=SC1090
            . "$f"; DONNE=1 ;;
    esac
done

case "$COMMANDE" in
    liste)
        printf '%-13s %-23s %-16s %-8s %s\n' MODULE PAQUET SECOURS GROUPE DESCRIPTION
        for m in "${M_ORDRE[@]}"; do printf '%-13s %-23s %-16s %-8s %s\n' "$m" "${M_PAQUET[$m]}" "${M_SOURCE[$m]}" "${M_GROUPE[$m]}" "${M_DESC[$m]}"; done
        echo; printf '%-13s %-23s %s\n' PROFIL METAPAQUET MODULES
        for p in "${P_ORDRE[@]}"; do printf '%-13s %-23s %s\n' "$p" "${P_META[$p]}" "${P_MODULES[$p]}"; done
        exit 0 ;;
    menu|menuconfig) menu; exit $? ;;
esac

# nothing said: the menu, unless a .config is already there and there is no terminal
if [ "$DONNE" = 0 ] && [ "$COMMANDE" != plan ]; then
    if [ -t 0 ] && [ -t 1 ]; then menu || exit $?
    elif [ ! -f "$FICHIER_CONFIG" ]; then mourir "ni terminal pour le menu, ni .config, ni CLE=valeur (--help)"; fi
fi
# the command line first; a .config fills what it left out, only when no module/profile was named
if [ -z "${PROFIL:-}${MODULES:-}" ]; then lire_config; fi
: "${CIBLE:=natif}" "${MODE:=auto}" "${PROFIL:=dsp}" "${MODULES:=}"
case "$MODE" in auto|deb|source) ;; *) mourir "MODE=$MODE : auto, deb ou source" ;; esac
[ -n "${P_META[$PROFIL]:-}" ] || mourir "PROFIL=$PROFIL inconnu (./compile.sh liste)"
[ -f "$SRC/lib/cibles/$CIBLE.sh" ] || mourir "CIBLE=$CIBLE inconnue : $(cd "$SRC/lib/cibles" && ls *.sh | sed 's/\.sh$//' | tr '\n' ' ')"
modules_choisis >/dev/null || exit 1
export CIBLE MODE PROFIL MODULES SORTIE

if [ "$COMMANDE" = plan ]; then
    echo "CIBLE=$CIBLE MODE=$MODE PROFIL=$PROFIL MODULES=$(modules_choisis | paste -sd,)"; plan_modules; exit 0
fi
etape "banc GSM : CIBLE=$CIBLE MODE=$MODE PROFIL=$PROFIL MODULES=$(modules_choisis | paste -sd, | grep . || echo -)"
# shellcheck disable=SC1090
. "$SRC/lib/cibles/$CIBLE.sh"
cible_"$CIBLE"
