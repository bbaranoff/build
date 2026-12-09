#!/bin/bash
# lib/menu.sh - the selector, kernel style: a Kconfig generated from config/*.conf, shown by
# menuconfig (tools/kconfig, kconfiglib), saved as .config (CONFIG_X=y / # CONFIG_X is not set).
KCONF="$SORTIE/kconfig/Kconfig"
: "${FICHIER_CONFIG:=$SRC/.config}"

declare -A GROUPE_TITRE=([coeur]="Le coeur du banc" [radio]="Radio et couche 1" [voix]="Voix" [donnees]="Donnees : GPRS, 4G, SMS"
    [reseau]="Reseau entre machines" [outils]="Outils" [bureau]="Bureau" [image]="Images et construction")
GROUPES="coeur radio voix donnees reseau outils bureau image"

generer_kconfig() {
    local m p g cond
    mkdir -p "$(dirname "$KCONF")"
    {
        echo 'mainmenu "Banc GSM - ce qui est construit (un module = un .deb)"'
        echo; echo 'choice'; echo '	prompt "Cible"'; echo '	default CIBLE_NATIF'
        echo 'config CIBLE_NATIF';  echo '	bool "natif  - cette machine (apt install)"'
        echo 'config CIBLE_DOCKER'; echo '	bool "docker - une image (Dockerfile)"'
        echo 'config CIBLE_ISO';    echo '	bool "iso    - une ISO live amd64"'
        echo 'config CIBLE_ARM';    echo '	bool "arm    - une image SD (armbian/build)"'
        echo 'endchoice'
        echo; echo 'choice'; echo '	prompt "Paquets"'; echo '	default MODE_AUTO'
        echo '	help'; echo '	  D ou vient chaque module. auto : le .deb du PPA, et s il n y en a pas pour'
        echo '	  cette machine le meme .deb construit ici depuis les sources.'
        echo 'config MODE_AUTO';   echo '	bool "auto   - le .deb du PPA, les sources en secours"'
        echo 'config MODE_DEB';    echo '	bool "deb    - le PPA seulement"'
        echo 'config MODE_SOURCE'; echo '	bool "source - tout construit ici"'
        echo 'endchoice'
        echo; echo 'choice'; echo '	prompt "Profil"'; echo '	default PROFIL_DSP'
        for p in "${P_ORDRE[@]}"; do
            echo "config PROFIL_$(symbole "$p")"
            echo "	bool \"$(printf '%-6s' "$p") - ${P_DESC[$p]//\"/}\""
            [ "${P_META[$p]}" = - ] || { echo '	help'; echo "	  Metapaquet ${P_META[$p]}. Modules : ${P_MODULES[$p]}"; }
        done
        echo 'endchoice'
        echo; echo 'config ARM_BOARD'; echo '	string "Carte (BOARD d armbian/build)"'; echo '	depends on CIBLE_ARM'; echo '	default "rpi4b"'
        echo 'config IMAGE_DOCKER'; echo '	string "Nom de l image docker"'; echo '	depends on CIBLE_DOCKER'; echo '	default "osmo-banc:latest"'
        for g in $GROUPES; do
            echo; echo "menu \"${GROUPE_TITRE[$g]}\""
            for m in "${M_ORDRE[@]}"; do
                [ "${M_GROUPE[$m]}" = "$g" ] || continue
                cond=""; for p in "${P_ORDRE[@]}"; do
                    case " ${P_MODULES[$p]} " in *" $m "*) cond="${cond:+$cond || }PROFIL_$(symbole "$p")" ;; esac
                done
                echo "config MOD_$(symbole "$m")"
                # a module of the chosen profile is not a question: it is in
                if [ -n "$cond" ]; then echo "	bool \"$m - ${M_DESC[$m]//\"/}\" if !($cond)"; echo "	default y if $cond"
                else echo "	bool \"$m - ${M_DESC[$m]//\"/}\""; fi
                echo "	default ${M_DEFAUT[$m]}"
                echo '	help'; echo "	  Paquet ${M_PAQUET[$m]}. Secours : ${M_SOURCE[$m]}."
            done
            echo 'endmenu'
        done
    } > "$KCONF"
}

menu() {        # the menu itself; needs a terminal
    generer_kconfig
    command -v python3 >/dev/null || mourir "python3 manquant (le menu est kconfiglib)"
    [ -t 0 ] && [ -t 1 ] || mourir "le menu demande un terminal ; sans terminal : ./compile.sh CIBLE=... PROFIL=... MODULES=..."
    KCONFIG_CONFIG="$FICHIER_CONFIG" python3 "$SRC/tools/kconfig/menuconfig.py" "$KCONF"
}
config_defaut() { generer_kconfig; KCONFIG_CONFIG="$FICHIER_CONFIG" python3 "$SRC/tools/kconfig/alldefconfig.py" "$KCONF" >/dev/null; }

# .config -> CIBLE, MODE, PROFIL, MODULES (only what the command line did not give)
lire_config() {
    local f="$FICHIER_CONFIG" l s m liste=""
    [ -f "$f" ] || return 0
    while IFS= read -r l; do
        case "$l" in CONFIG_*=*) ;; *) continue ;; esac
        s="${l#CONFIG_}"; s="${s%%=*}"; local v="${l#*=}"; v="${v%\"}"; v="${v#\"}"
        case "$s" in
            CIBLE_*)  [ "$v" = y ] && : "${CIBLE:=$(echo "${s#CIBLE_}" | tr A-Z a-z)}" ;;
            MODE_*)   [ "$v" = y ] && : "${MODE:=$(echo "${s#MODE_}" | tr A-Z a-z)}" ;;
            PROFIL_*) [ "$v" = y ] && : "${PROFIL:=$(echo "${s#PROFIL_}" | tr A-Z a-z)}" ;;
            ARM_BOARD)    : "${BOARD:=$v}" ;;
            IMAGE_DOCKER) : "${IMAGE:=$v}" ;;
            MOD_*) [ "$v" = y ] && for m in "${M_ORDRE[@]}"; do [ "MOD_$(symbole "$m")" = "$s" ] && liste="${liste:+$liste,}$m"; done ;;
        esac
    done < "$f"
    : "${MODULES:=$liste}"
}
