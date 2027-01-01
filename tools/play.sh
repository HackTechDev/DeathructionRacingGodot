#!/usr/bin/env bash
# Lance le jeu, en le préparant d'abord si besoin.
set -euo pipefail

usage() {
	cat <<'AIDE'
Usage : tools/play.sh [--help] [options de Godot]

Exemple : tools/play.sh --fullscreen

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH, puis parmi les
Godot_v4…_linux.x86_64 du dossier personnel : le plus récent est choisi.
AIDE
}

case "${1:-}" in
	-h | --help) usage; exit 0 ;;
esac

# Le plus récent des Godot 4 stables rangés dans le dossier personnel.
newest_godot() {
	find "$HOME" -maxdepth 5 -name '.?*' -prune -o \
		-type f -name "Godot_v4*-stable_linux.$(uname -m)" -perm -u+x -printf '%f\t%p\n' 2>/dev/null \
		| sort -V | tail -n 1 | cut -f 2-
}

if [[ -n "${GODOT:-}" ]]; then
	godot="$(command -v -- "$GODOT" || true)"
else
	godot="$(command -v godot || command -v godot4 || newest_godot || true)"
fi
if [[ -z "$godot" ]]; then
	echo "Godot introuvable. Indiquez son chemin dans la variable GODOT." >&2
	exit 1
fi
godot="$(realpath -- "$godot")"
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

version="$("$godot" --headless --version | tail -n 1)"
echo "Godot $version"

# Après un clonage, une mise à jour du jeu ou un changement de Godot, les fichiers doivent
# être importés de nouveau, sans quoi de nouvelles classes resteraient inconnues.
stamp=".godot/play_version"
if [[ "$(cat "$stamp" 2>/dev/null)" != "$version" ]] \
		|| [[ -n "$(find project.godot scripts scenes resources ui -newer "$stamp" -print -quit)" ]]; then
	echo "Préparation du jeu..."
	"$godot" --headless --path . --import > /dev/null
	echo "$version" > "$stamp"
fi

exec "$godot" --path . "$@"
