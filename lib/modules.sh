#!/bin/bash
# lib/modules.sh - one module = one .deb: the PPA first, the sources as a rescue.
#
#   MODE=auto    (default) apt installs the package from ppa:pl4ystore/ppa; when there is none for
#                this machine (not published, another architecture, no network to Launchpad) or
#                when apt fails, the module is built HERE from its sources into the same .deb
#                (osmo-ppa/ppa.sh --binary, the recipe Launchpad runs), then installed.
#   MODE=deb     packages only: a missing package is an error.
#   MODE=source  sources only: every module is built here.
#
# What is built here ends in +local1 (for the same commit apt prefers it to the PPA's) and
# stays in output/debs: the next run installs it without building again.

declare -A RESULTAT=()
DEBS="$SORTIE/debs"; ARBRES="$SORTIE/src"; JOURNAUX="$SORTIE/logs"
SUFFIXE_LOCAL="${SUFFIXE_LOCAL:-+local1}"
_OUTILS_SRC=0

# the version apt would take, ONLY from the PPA, Osmocom's repository or a .deb built here: Ubuntu has
# packages of the same name (gr-gsm, unpatched) that must not pass for a module of the bench
: "${ORIGINES:=$PPA_URI downloads.osmocom.org}"
candidat() {
    local v o
    v="$(apt-cache policy "$1" 2>/dev/null | awk '/Candidat|Candidate/ { if ($2 != "(none)" && $2 != "(aucun)") print $2 }')"
    [ -n "$v" ] || return 0
    case "$v" in *+local*) echo "$v"; return 0 ;; esac
    for o in $ORIGINES; do
        apt-cache madison "$1" 2>/dev/null | awk -F'|' -v v="$v" '{ gsub(/ /, "", $2) } $2 == v' | grep -qF "$o" && { echo "$v"; return 0; }
    done
    return 0
}
installe() { dpkg-query -W -f '${Status} ${Version}' "$1" 2>/dev/null | sed -n 's/^install ok installed //p'; }
a_ppa()    { grep -rqsF "$PPA_URI" /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null; }
deb_local() { ls -1t "$DEBS"/"$1"_*.deb 2>/dev/null | head -1; }

# ── the repositories: the PPA (with its sources), then Osmocom's (package osmo-banc-repo) ──
depots() {
    etape "depots apt : $PPA_ID, puis celui d'Osmocom (osmo-banc-repo)"
    mkdir -p "$DEBS" "$ARBRES" "$JOURNAUX"
    apt-get update -q >/dev/null 2>&1 || dire "apt update : en echec (pas de reseau ?), on continue avec ce qu'apt connait"
    if [ "$MODE" != source ] && ! a_ppa; then
        command -v add-apt-repository >/dev/null 2>&1 \
            || apt-get install -y -q --no-install-recommends software-properties-common ca-certificates gnupg >/dev/null
        if add-apt-repository -y -s "$PPA_ID" >"$JOURNAUX/ppa.log" 2>&1; then apt-get update -q >/dev/null 2>&1 || true
        else dire "PPA injoignable ($JOURNAUX/ppa.log) : tout passera par les sources"; fi
    fi
    module_un repo osmo-banc-repo ppa:osmo-all || return 1
    apt-get update -q >/dev/null 2>&1 || dire "apt update apres osmo-banc-repo : en echec"
}

# ── the rescue ───────────────────────────────────────────────────────────────
cloner() {      # cloner <repository name>: clone, or pull (ff-only) what is there
    local r="$1" d="$ARBRES/$1"
    if [ -d "$d/.git" ]; then git -C "$d" pull -q --ff-only 2>/dev/null || dire "$r : pull impossible, on garde l'arbre tel quel"
    else rm -rf "$d"; git clone -q "$DEPOTS_URL/$r" "$d" || { erreur "$r : clone de $DEPOTS_URL/$r impossible (depot prive ? gh auth setup-git, ou DEPOTS_URL=file:///chemin)"; return 1; }; fi
}
outils_source() {
    [ "$_OUTILS_SRC" = 1 ] && return 0
    dire "secours : outils de construction (git, dpkg-dev, debhelper) et osmo-ppa (la recette du PPA)"
    apt-get install -y -q --no-install-recommends git ca-certificates dpkg-dev debhelper build-essential fakeroot >"$JOURNAUX/outils-source.log" 2>&1 \
        || { erreur "outils de construction non installes ($JOURNAUX/outils-source.log)"; return 1; }
    git config --global --add safe.directory '*' 2>/dev/null || true
    cloner osmo-ppa || return 1
    _OUTILS_SRC=1
}
depuis_sources() {      # depuis_sources <module> <package> <source>: leaves the .deb in output/debs
    local m="$1" paquet="$2" source="$3" nom arbre log="$JOURNAUX/$1.source.log"
    case "$source" in
        -|'') erreur "$m : pas de secours par les sources (paquet d'Osmocom ou d'Ubuntu)"; return 1 ;;
    esac
    # a sibling built from the same source package may have left it (c54x-exe and grgsm-exe)
    if [ "$MODE" != source ] || [ -n "${_DEJA[$source]:-}" ]; then [ -n "$(deb_local "$paquet")" ] && return 0; fi
    outils_source || return 1
    case "$source" in
        git)   nom="$m"; cloner "$m" || return 1; arbre="$ARBRES/$m" ;;
        ppa:*) nom="${source#ppa:}"; arbre="$ARBRES/osmo-ppa/$nom"
               [ -x "$arbre/assemble.sh" ] || { erreur "$m : osmo-ppa/$nom n'a pas d'assemble.sh"; return 1; } ;;
        *)     erreur "$m : source inconnue « $source » (config/modules.conf)"; return 1 ;;
    esac
    dire "$m : dependances de construction (apt build-dep), puis ppa.sh --binary  [journal : $log]"
    {
        apt-get build-dep -y -q "$arbre" \
        && env GSM_ROOT="$ARBRES" "$ARBRES/osmo-ppa/ppa.sh" --only "$nom" --binary --fetch \
               --series "$SERIE" --suffix "$SUFFIXE_LOCAL" --out "$DEBS"
    } >"$log" 2>&1 || { erreur "$m : construction en echec"; tail -12 "$log" >&2; return 1; }
    _DEJA[$source]=1
    [ -n "$(deb_local "$paquet")" ] || { erreur "$m : la construction n'a pas donne $paquet (voir $log)"; return 1; }
}
declare -A _DEJA=()

# ── one module ───────────────────────────────────────────────────────────────
module_un() {   # module_un <module> <package> <source>
    local m="$1" paquet="$2" source="$3" v f
    if [ "$MODE" != source ]; then
        v="$(candidat "$paquet")"
        if [ -n "$v" ] && [[ "$v" != *+local* || -n "$(installe "$paquet")" ]]; then
            if apt-get install -y -q "$paquet=$v" >"$JOURNAUX/$m.deb.log" 2>&1; then
                RESULTAT[$m]="deb      $paquet $(installe "$paquet")"; dire "$m : paquet $paquet $(installe "$paquet")"; return 0
            fi
            dire "$m : apt install $paquet en echec ($JOURNAUX/$m.deb.log)"
        else dire "$m : pas de paquet $paquet pour cette machine ($(dpkg --print-architecture))"; fi
        if [ "$MODE" = deb ]; then RESULTAT[$m]="ECHEC    pas de paquet, et MODE=deb interdit les sources"; erreur "$m : ${RESULTAT[$m]#ECHEC    }"; return 1; fi
        dire "$m : secours par les sources"
    fi
    if depuis_sources "$m" "$paquet" "$source"; then
        f="$(deb_local "$paquet")"
        if apt-get install -y -q "$f" >"$JOURNAUX/$m.install.log" 2>&1; then
            RESULTAT[$m]="sources  $paquet $(installe "$paquet")"; dire "$m : construit ici, $(basename "$f")"; return 0
        fi
        erreur "$m : $f construit mais non installe"; tail -8 "$JOURNAUX/$m.install.log" >&2
    fi
    RESULTAT[$m]="ECHEC    voir $JOURNAUX/$m.*.log"; return 1
}

# ── all of them ──────────────────────────────────────────────────────────────
installer_modules() {
    local m rc=0 choisis; mapfile -t choisis < <(modules_choisis)
    depots || { erreur "osmo-banc-repo (le depot d'Osmocom) n'a pas pu etre installe"; rc=1; }
    etape "modules (${#choisis[@]}) : le paquet d'abord, les sources en secours [MODE=$MODE]"
    for m in "${choisis[@]}"; do module_un "$m" "${M_PAQUET[$m]}" "${M_SOURCE[$m]}" || rc=1; done
    if [ "${PROFIL:-aucun}" != aucun ]; then
        etape "profil $PROFIL : metapaquet ${P_META[$PROFIL]}"
        module_un "profil:$PROFIL" "${P_META[$PROFIL]}" "${P_SOURCE[$PROFIL]}" || rc=1
    fi
    etape "bilan"
    for m in repo "${choisis[@]}" ${PROFIL:+profil:$PROFIL}; do
        [ -n "${RESULTAT[$m]:-}" ] && printf '  %-16s %s\n' "$m" "${RESULTAT[$m]}"
    done | tee "$JOURNAUX/bilan.txt"
    return $rc
}

# what would be done, nothing changed (apt must already know the PPA to say « paquet »)
plan_modules() {
    local m v
    printf '%-14s %-24s %-44s %s\n' MODULE PAQUET "LE PAQUET (apt)" "LE SECOURS"
    for m in $(modules_choisis); do
        v="$(candidat "${M_PAQUET[$m]}")"
        printf '%-14s %-24s %-44s %s\n' "$m" "${M_PAQUET[$m]}" "${v:-absent}" "${M_SOURCE[$m]}"
    done
    [ "${PROFIL:-aucun}" = aucun ] || printf '%-14s %-24s %-44s %s\n' "profil:$PROFIL" "${P_META[$PROFIL]}" "$(candidat "${P_META[$PROFIL]}" | grep . || echo absent)" "${P_SOURCE[$PROFIL]}"
    a_ppa || echo "(le PPA $PPA_ID n'est pas dans les sources apt de cette machine : « absent » y est attendu)"
}
