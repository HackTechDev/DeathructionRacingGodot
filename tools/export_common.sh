# Partie commune des scripts d'export. À charger avec « source », pas à lancer.
# Le script appelant définit usage(), puis appelle prepare_export "$@".

readonly NAME="DeathructionRacing"

fail() {
	echo "Erreur : $*" >&2
	exit 1
}

# Échoue en montrant le journal de Godot.
fail_with_log() {
	cat "$log" >&2
	fail "$@"
}

# Lit les options, trouve Godot et crée le dossier de travail.
# Définit : mode, suffix, godot, project, work, log, version, templates.
prepare_export() {
	mode="release"
	local argument
	for argument in "$@"; do
		case "$argument" in
			--debug) mode="debug" ;;
			-h | --help) usage; exit 0 ;;
			*) usage >&2; fail "option inconnue : $argument" ;;
		esac
	done
	suffix=""
	if [[ "$mode" == "debug" ]]; then
		suffix="-debug"
	fi

	godot="$(command -v -- "${GODOT:-godot}")" \
		|| fail "Godot introuvable. Indiquez son chemin dans la variable GODOT (voir --help)."
	# Le script change de dossier : un chemin relatif ne serait plus valable.
	godot="$(realpath -- "$godot")"

	cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
	project="$PWD"

	# « 4.7.2.stable.official.ed1daf0bf » devient « 4.7.2.stable ».
	version="$("$godot" --version | tail -n 1 | sed -E 's/\.(official|custom_build).*$//')"
	templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version"

	# Tout est préparé à part : un échec laisse l'export précédent intact.
	work="$(mktemp -d)"
	trap 'rm -rf -- "$work"' EXIT
	log="$work/godot.log"

	# Sans ce fichier, Godot importerait les images déjà exportées comme des ressources du jeu.
	mkdir -p export
	touch export/.gdignore
}

require_template() {
	[[ -f "$templates/$1" ]] || fail "modèle d'export absent : $templates/$1
Dans Godot : Éditeur > Gérer les modèles d'exportation > Télécharger et installer."
}

# Lance une commande de 60 s au plus ; une erreur de Godot dans le journal compte comme un échec.
run_checked() {
	timeout 60 "$@" > "$log" 2>&1 && ! grep -q "ERROR:" "$log"
}

run_godot() {
	"$godot" --headless --path "$project" "$@" > "$log" 2>&1 && ! grep -q "ERROR:" "$log"
}

# export_preset <préréglage> <fichier produit>
export_preset() {
	echo "Godot $version, version $mode"
	echo "Import des ressources..."
	run_godot --import || fail_with_log "l'import a échoué."
	echo "Export..."
	mkdir -p "$(dirname -- "$2")"
	run_godot "--export-$mode" "$1" "$2" || fail_with_log "l'export a échoué."
	[[ -s "$2" ]] || fail_with_log "l'export n'a rien produit."
}

# Joint les radios du projet au jeu exporté, à côté de l'exécutable : $1 est son dossier.
# Tout ce qui est listé ici sera distribué avec le jeu.
add_radios() {
	[[ -s "$project/radios/radios.json" ]] || return 0
	mkdir -p "$1/radios"
	(cd -- "$project/radios" && find . -type f ! -path '*/.*' -print0 | xargs -0 cp --parents -t "$1/radios")
	echo "Radios jointes au jeu :"
	(cd -- "$1/radios" && find . -type f -printf '  %P\n' | sort)
}
