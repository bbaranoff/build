#!/bin/bash
# lib/commun.sh - what every part of build/ shares: paths, messages, the two tables of config/.
set -uo pipefail
: "${SRC:=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)}"
: "${SORTIE:=$SRC/output}"            # debs/ images/ logs/ src/ (as armbian/build: output/)
: "${PPA_ID:=ppa:pl4ystore/ppa}"
: "${PPA_URI:=ppa.launchpadcontent.net/pl4ystore/ppa}"
: "${DEPOTS_URL:=https://github.com/bbaranoff}"
: "${SERIE:=noble}"
export DEBIAN_FRONTEND=noninteractive GIT_TERMINAL_PROMPT=0

dire()   { printf '[build] %s\n' "$*"; }
etape()  { printf '\n\033[1m== %s\033[0m\n' "$*"; }
erreur() { printf '[build] ERREUR : %s\n' "$*" >&2; }
mourir() { erreur "$*"; exit 1; }
rogner() { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; printf '%s' "${s%"${s##*[![:space:]]}"}"; }
symbole() { local s="${1^^}"; printf '%s' "${s//[-.]/_}"; }      # lora-link -> LORA_LINK
root_requis() { [ "$(id -u)" = 0 ] || mourir "il faut etre root (apt installe des paquets) : sudo $0 $*"; }

# the tables: userpatches/ wins over config/ (as armbian/build)
fichier_conf() { if [ -f "$SRC/userpatches/$1" ]; then echo "$SRC/userpatches/$1"; else echo "$SRC/config/$1"; fi; }

declare -a M_ORDRE=() P_ORDRE=()
declare -A M_PAQUET=() M_SOURCE=() M_GROUPE=() M_DEFAUT=() M_DESC=()
declare -A P_META=() P_SOURCE=() P_MODULES=() P_DESC=()
charger_tables() {
    local n p s g d t
    M_ORDRE=(); P_ORDRE=()
    while IFS='|' read -r n p s g d t; do
        n="$(rogner "$n")"; case "$n" in ''|'#'*) continue ;; esac
        M_ORDRE+=("$n"); M_PAQUET[$n]="$(rogner "$p")"; M_SOURCE[$n]="$(rogner "$s")"
        M_GROUPE[$n]="$(rogner "$g")"; M_DEFAUT[$n]="$(rogner "$d")"; M_DESC[$n]="$(rogner "$t")"
    done < "$(fichier_conf modules.conf)"
    while IFS='|' read -r n p s g t; do
        n="$(rogner "$n")"; case "$n" in ''|'#'*) continue ;; esac
        P_ORDRE+=("$n"); P_META[$n]="$(rogner "$p")"; P_SOURCE[$n]="$(rogner "$s")"
        P_MODULES[$n]="$(rogner "$g")"; P_DESC[$n]="$(rogner "$t")"
    done < "$(fichier_conf profils.conf)"
    [ ${#M_ORDRE[@]} -gt 0 ] || mourir "config/modules.conf : aucun module"
}

# the modules chosen: PROFIL's + MODULES=a,b (or « tous »), in the order of the table
modules_choisis() {
    local -A v=(); local m
    [ "${PROFIL:-aucun}" = aucun ] || for m in ${P_MODULES[$PROFIL]:-}; do [ "$m" = - ] || v[$m]=1; done
    for m in ${MODULES//,/ }; do
        if [ "$m" = tous ]; then for m in "${M_ORDRE[@]}"; do v[$m]=1; done; break; fi
        [ -n "${M_PAQUET[$m]:-}" ] || mourir "module inconnu : $m (./compile.sh liste)"
        v[$m]=1
    done
    for m in "${M_ORDRE[@]}"; do [ -n "${v[$m]:-}" ] && echo "$m"; done
    return 0
}
