#!/bin/bash
# cible natif - this machine (or the inside of an image: docker, iso and arm all end here).
cible_natif() {
    root_requis "CIBLE=natif"
    [ "$(. /etc/os-release; echo "$VERSION_CODENAME")" = "$SERIE" ] \
        || dire "ATTENTION : le PPA est construit pour Ubuntu $SERIE, cette machine est $(. /etc/os-release; echo "$PRETTY_NAME")"
    installer_modules
}
