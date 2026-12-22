#!/usr/bin/env bash
# Lance le jeu (ou l\047éditeur avec --editor).
exec godot --path "$(dirname "$(readlink -f "$0")")" "$@"
