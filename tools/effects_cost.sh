#!/usr/bin/env bash
# Mesure le coût de chaque effet graphique sur cette machine. Ouvre une fenêtre.
set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
	cat <<'AIDE'
Usage : tools/effects_cost.sh [circuit ciel]...

Sans argument, mesure « classique » à midi, de nuit puis sous la pluie.
Les noms sont ceux des fichiers de scenes/tracks/ et de resources/skies/.
L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH.
Fermez les autres programmes : ils fausseraient la mesure.
AIDE
	exit 0
fi

godot="$(command -v -- "${GODOT:-godot}")" || {
	echo "Godot introuvable. Indiquez son chemin dans la variable GODOT." >&2
	exit 1
}
godot="$(realpath -- "$godot")"
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

(($# > 0)) || set -- classique midi classique nuit classique pluie
while (($# >= 2)); do
	XDG_DATA_HOME="$work" XDG_CONFIG_HOME="$work" "$godot" --path . --audio-driver Dummy \
		--script res://tools/effects_cost.gd -- "$1" "$2" 2>&1 | grep -E " ms|ERROR" || true
	shift 2
done
