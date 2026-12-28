#!/usr/bin/env bash
# Exporte le jeu pour Linux (x86_64) : un exécutable autonome et son archive.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/export_common.sh"

usage() {
	cat <<'AIDE'
Usage : tools/export_linux.sh [--debug] [--help]

  --debug   exporte une version de débogage (console, messages d'erreur détaillés)

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH :
  GODOT=/chemin/vers/Godot_v4.7.2-stable_linux.x86_64 tools/export_linux.sh

Résultat dans export/linux/.
AIDE
}

prepare_export "$@"
require_template "linux_$mode.x86_64"

file="$NAME$suffix.x86_64"
archive="$NAME$suffix-linux-x86_64.tar.gz"
output="$project/export/linux"

export_preset "Linux" "$work/$NAME/$file"
chmod +x "$work/$NAME/$file"

echo "Vérification du démarrage..."
run_checked "$work/$NAME/$file" --headless --quit-after 60 \
	|| fail_with_log "le jeu exporté ne démarre pas correctement."

cp LICENSE "$work/$NAME/"
add_radios "$work/$NAME"
tar -czf "$work/$archive" -C "$work" "$NAME"

mkdir -p "$output"
mv -f -- "$work/$NAME/$file" "$work/$archive" "$output/"
add_radios "$output" > /dev/null

echo "Terminé :"
du -h -- "$output/$file" "$output/$archive"
