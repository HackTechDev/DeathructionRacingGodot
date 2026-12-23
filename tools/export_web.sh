#!/usr/bin/env bash
# Exporte le jeu pour navigateur (WebAssembly) : un dossier à héberger et son archive.
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/export_common.sh"

usage() {
	cat <<'AIDE'
Usage : tools/export_web.sh [--debug] [--help]

  --debug   exporte une version de débogage (messages détaillés dans la console du navigateur)

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH :
  GODOT=/chemin/vers/Godot_v4.7.2-stable_linux.x86_64 tools/export_web.sh

Résultat dans export/web/. Un navigateur refuse d'ouvrir le jeu directement depuis
le disque : il faut un serveur, par exemple
  python3 -m http.server 8000 --bind 127.0.0.1 --directory export/web/DeathructionRacing
AIDE
}

prepare_export "$@"
# Version sans fils d'exécution : elle marche chez tous les hébergeurs, sans en-têtes spéciaux.
require_template "web_nothreads_$mode.zip"
command -v zip > /dev/null || fail "la commande zip est introuvable. Installez le paquet zip."

folder="$NAME$suffix"
archive="$NAME$suffix-web.zip"
output="$project/export/web"

export_preset "Web" "$work/$folder/index.html"
for file in index.js index.wasm index.pck; do
	[[ -s "$work/$folder/$file" ]] || fail_with_log "fichier absent de l'export : $file"
done

# Le contenu est vérifié avec Godot : le lancement dans un navigateur reste à essayer.
echo "Vérification du contenu..."
run_checked "$godot" --headless --main-pack "$work/$folder/index.pck" --quit-after 60 \
	|| fail_with_log "le jeu exporté ne démarre pas correctement."

cp LICENSE "$work/$folder/"
# index.html à la racine de l'archive, comme le demande itch.io.
(cd "$work/$folder" && zip -q -r "$work/$archive" .)

mkdir -p "$output"
rm -rf -- "${output:?}/$folder"
mv -f -- "$work/$folder" "$work/$archive" "$output/"

echo "Terminé :"
du -sh -- "$output/$folder" "$output/$archive"
echo "Pour essayer, lancez cette commande puis ouvrez http://localhost:8000 :"
echo "  python3 -m http.server 8000 --bind 127.0.0.1 --directory '$output/$folder'"
