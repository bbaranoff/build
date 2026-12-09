# Makefile - the kernel-style names of compile.sh.
#   make menuconfig     the menu, writes .config        make defconfig   .config with the defaults
#   make                builds what .config describes   make plan | liste
#   make docker | iso | arm | natif                     the target, the rest from .config
.DEFAULT_GOAL := build
.PHONY: build menuconfig defconfig plan liste docker iso arm natif
menuconfig:      ; @./compile.sh menu
defconfig:       ; @bash -c '. lib/commun.sh; . lib/menu.sh; charger_tables; config_defaut' && echo ".config ecrit (valeurs par defaut)"
build:           ; @test -f .config || { echo "pas de .config : make menuconfig (ou make defconfig)"; exit 1; }; ./compile.sh </dev/null
plan liste:      ; @./compile.sh $@
docker iso arm natif: ; @./compile.sh CIBLE=$@
