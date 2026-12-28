#!/usr/bin/env bash
# Exporte le jeu pour Windows (x86_64), depuis Linux : un exécutable autonome et son archive.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/export_common.sh"

usage() {
	cat <<'AIDE'
Usage : tools/export_windows.sh [--debug] [--help]

  --debug   exporte une version de débogage (messages d'erreur détaillés)

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH :
  GODOT=/chemin/vers/Godot_v4.7.2-stable_linux.x86_64 tools/export_windows.sh

Résultat dans export/windows/. Le contenu du jeu est vérifié, mais l'exécutable
lui-même ne peut être essayé que sous Windows.
AIDE
}

prepare_export "$@"
command -v zip > /dev/null || fail "la commande « zip » est introuvable."
require_template "windows_${mode}_x86_64.exe"

file="$NAME$suffix.exe"
archive="$NAME$suffix-windows-x86_64.zip"
output="$project/export/windows"

export_preset "Windows" "$work/$NAME/$file"

# Un .exe ne se lance pas ici : le Godot de Linux joue les données qu'il embarque.
echo "Vérification du contenu..."
mkdir "$work/data"
(cd -- "$work/data" && XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/data" \
	run_checked "$godot" --headless --main-pack "$work/$NAME/$file" --quit-after 60) \
	|| fail_with_log "le contenu exporté ne démarre pas correctement."

cp LICENSE "$work/$NAME/LICENSE.txt"
add_radios "$work/$NAME"
(cd -- "$work" && zip -qr "$archive" "$NAME")

mkdir -p "$output"
mv -f -- "$work/$NAME/$file" "$work/$archive" "$output/"
add_radios "$output" > /dev/null

echo "Terminé :"
du -h -- "$output/$file" "$output/$archive"
