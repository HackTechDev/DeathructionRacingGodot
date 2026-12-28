#!/usr/bin/env bash
# Lance les tests : unités, écrans, puis une partie simulée par mode et par variante.
set -euo pipefail

usage() {
	cat <<'AIDE'
Usage : tools/test.sh [--quick] [--help] [motif]

  --quick   tests unitaires, écrans, chocs contre un mur, direction, bélier, armes et looping seulement
  motif     seulement les tests dont le nom contient ce motif, comme « simulate 15 »

L'exécutable Godot est cherché dans la variable GODOT, puis dans le PATH.
JOBS règle le nombre de parties simulées en même temps (2 par défaut).
Les records et réglages du joueur ne sont pas touchés. Le rendu n'est pas vérifié.
AIDE
}

quick=""
pattern=""
for argument in "$@"; do
	case "$argument" in
		--quick) quick=1 ;;
		-h | --help) usage; exit 0 ;;
		-*) usage >&2; exit 2 ;;
		*) pattern="$argument" ;;
	esac
done

godot="$(command -v -- "${GODOT:-godot}")" || {
	echo "Godot introuvable. Indiquez son chemin dans la variable GODOT." >&2
	exit 1
}
godot="$(realpath -- "$godot")"
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
export godot work

# Lance un script de test. Toute erreur ou tout avertissement de Godot est un échec.
run_test() {
	local script="$1" name log
	shift
	name="$script $*"
	log="$work/${name//[^a-z0-9]/_}"
	mkdir -p "$log.data"
	if XDG_DATA_HOME="$log.data" XDG_CONFIG_HOME="$log.data" timeout 300 \
			"$godot" --headless --path . --fixed-fps 60 \
			--script "res://tests/$script.gd" -- "$@" > "$log" 2>&1 \
			&& grep -q "^RÉSULTAT" "$log" && ! grep -qE "ERROR|WARNING" "$log"; then
		echo "ok     $name  $(grep "^INFO" "$log" | tr '\n' ' ')"
	else
		echo "ÉCHEC  $name"
		sed 's/^/       /' "$log" | head -n 40
		return 1
	fi
}
export -f run_test

"$godot" --headless --path . --import > "$work/import" 2>&1 || { cat "$work/import"; exit 1; }

tests=("unit" "screens" "walls" "steering" "steering simulation" "ram" "weapons" "loop" "unstick" "slowdown")
if [[ -z "$quick" ]]; then
	# Les modes tiennent sur la ligne de leur énumération.
	modes="$(grep '^enum Mode ' scripts/race/race_config.gd | tr ',' '\n' | wc -l)"
	for ((mode = 0; mode < modes; mode++)); do
		tests+=("simulate $mode")
	done
	tests+=("simulate 0 pluie" "simulate 0 piege" "simulate 0 huit" "simulate 0 rallye" "simulate 0 hiver" "simulate 0 defi" "simulate 0 sortie" "simulate 0 simulation" "simulate 3 simulation")
	tests+=("simulate 3 dessin" "simulate 3 pluie" "simulate 3 sortie" "simulate 6 camion" "simulate 6 tumbler" "simulate 1 tumbler")
	tests+=("simulate 15 arrestation" "simulate 15 huit" "simulate 16 detruit" "simulate 19 detruit" "simulate 0 championnat" "simulate 6 championnat" "simulate 12 championnat" "simulate 21 ville" "simulate 21 missions")
fi

selected="$(printf '%s\n' "${tests[@]}" | grep -F -- "$pattern")" || {
	echo "Aucun test ne contient « $pattern »." >&2
	exit 2
}
printf '%s\n' "$selected" \
	| xargs -P "${JOBS:-2}" -I{} bash -c 'run_test $1' _ {} \
	|| { echo "Des tests ont échoué." >&2; exit 1; }
echo "Tous les tests passent."
