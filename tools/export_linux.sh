#!/usr/bin/env bash
# Exporte le jeu pour Linux (x86_64) : un exécutable autonome et son archive.
set -euo pipefail

readonly PRESET="Linux"
readonly NAME="DeathructionRacing"

usage() {
	cat <<'AIDE'
Usage : tools/export_linux.sh [--debug] [--help]

  --debug   exporte une version de débogage (console, messages d'erreur détaillés)

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH :
  GODOT=/chemin/vers/Godot_v4.7.2-stable_linux.x86_64 tools/export_linux.sh

Résultat dans export/linux/.
AIDE
}

fail() {
	echo "Erreur : $*" >&2
	exit 1
}

mode="release"
for argument in "$@"; do
	case "$argument" in
		--debug) mode="debug" ;;
		-h | --help) usage; exit 0 ;;
		*) usage >&2; fail "option inconnue : $argument" ;;
	esac
done

godot="${GODOT:-godot}"
godot="$(command -v -- "$godot")" \
	|| fail "Godot introuvable. Indiquez son chemin dans la variable GODOT (voir --help)."
# Le script change de dossier : un chemin relatif ne serait plus valable.
godot="$(realpath -- "$godot")"

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
project="$PWD"

# « 4.7.2.stable.official.ed1daf0bf » devient « 4.7.2.stable ».
version="$("$godot" --version | tail -n 1)"
templates_version="$(sed -E 's/\.(official|custom_build).*$//' <<< "$version")"
template="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$templates_version/linux_$mode.x86_64"
[[ -f "$template" ]] || fail "modèle d'export absent : $template
Dans Godot : Éditeur > Gérer les modèles d'exportation > Télécharger et installer."

suffix=""
[[ "$mode" == "debug" ]] && suffix="-debug"
file="$NAME$suffix.x86_64"
archive="$NAME$suffix-linux-x86_64.tar.gz"
output="$project/export/linux"

# Tout est préparé à part : un échec laisse l'export précédent intact.
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
log="$work/godot.log"

run_godot() {
	"$godot" --headless --path "$project" "$@" > "$log" 2>&1 && ! grep -q "ERROR:" "$log"
}

echo "Godot $templates_version, version $mode"
echo "Import des ressources..."
run_godot --import || { cat "$log" >&2; fail "l'import a échoué."; }

echo "Export..."
mkdir "$work/$NAME"
run_godot "--export-$mode" "$PRESET" "$work/$NAME/$file" \
	|| { cat "$log" >&2; fail "l'export a échoué."; }
[[ -s "$work/$NAME/$file" ]] || { cat "$log" >&2; fail "aucun exécutable produit."; }
chmod +x "$work/$NAME/$file"

echo "Vérification du démarrage..."
if ! timeout 60 "$work/$NAME/$file" --headless --quit-after 60 > "$log" 2>&1 \
		|| grep -q "ERROR:" "$log"; then
	cat "$log" >&2
	fail "le jeu exporté ne démarre pas correctement."
fi

cp LICENSE "$work/$NAME/"
tar -czf "$work/$archive" -C "$work" "$NAME"

mkdir -p "$output"
mv -f -- "$work/$NAME/$file" "$work/$archive" "$output/"

echo "Terminé :"
du -h -- "$output/$file" "$output/$archive"
