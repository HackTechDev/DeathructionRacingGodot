#!/usr/bin/env bash
# Met à jour le site web du jeu : versions web et Linux, empreinte et tailles affichées.
set -euo pipefail

usage() {
	cat <<'AIDE'
Usage : tools/build_website.sh [--no-export] [--serve [port]] [--help]

  --no-export      reprend les exports déjà présents dans export/
  --serve [port]   sert ensuite le site en local (port 8000 par défaut)

Le site est cherché dans la variable DEATHRUCTION_WEBSITE, sinon dans
../DeathructionRacing_website à côté du projet. L'exécutable Godot est cherché
dans la variable GODOT, puis dans le PATH.

Remplace dans le site jeu/ et l'archive de telechargements/, refait SHA256SUMS et
corrige les tailles dans index.html. Les textes et les images ne changent pas, et
rien n'est mis en ligne.
AIDE
}

fail() {
	echo "Erreur : $*" >&2
	exit 1
}

# Taille en Mo (millions d'octets), arrondie.
megabytes() {
	echo "$((($1 + 500000) / 1000000))"
}

export_game=1
serve=""
port=8000
while [[ $# -gt 0 ]]; do
	case "$1" in
		--no-export) export_game="" ;;
		--serve)
			serve=1
			if [[ "${2:-}" =~ ^[0-9]+$ ]]; then
				port="$2"
				shift
			fi
			;;
		-h | --help) usage; exit 0 ;;
		*) usage >&2; fail "option inconnue : $1" ;;
	esac
	shift
done

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
site="${DEATHRUCTION_WEBSITE:-$project/../DeathructionRacing_website}"
web="$project/export/web/DeathructionRacing"
name="DeathructionRacing-linux-x86_64.tar.gz"
archive="$project/export/linux/$name"

# Le site est vérifié avant l'export, qui est long.
page="$site/index.html"
[[ -f "$page" ]] || fail "site introuvable : $page (indiquez son dossier dans DEATHRUCTION_WEBSITE)."
site="$(cd -- "$site" && pwd)"
page="$site/index.html"
# Sans ces textes, la page garderait en silence d'anciennes tailles.
for pattern in "telechargements/$name" 'Environ [0-9]+&nbsp;Mo' 'Archive de [0-9]+&nbsp;Mo'; do
	grep -qE -- "$pattern" "$page" || fail "texte attendu absent de $page : $pattern"
done

if [[ -n "$export_game" ]]; then
	"$project/tools/export_web.sh"
	"$project/tools/export_linux.sh"
fi
for file in index.html index.js index.wasm index.pck; do
	[[ -s "$web/$file" ]] || fail "export web absent ou incomplet : $web/$file (relancez sans --no-export)."
done
tar -tzf "$archive" > /dev/null 2>&1 \
	|| fail "archive Linux absente ou illisible : $archive (relancez sans --no-export)."

# Tout est préparé dans le site, à part : un échec laisse l'ancienne version intacte.
work="$(mktemp -d "$site/.maj.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT
cp -r -- "$web" "$work/jeu"
cp -- "$archive" "$work/$name"
(cd -- "$work" && sha256sum "$name" > SHA256SUMS)
web_size="$(megabytes "$(cat -- "$web"/index.{wasm,pck,js} | wc -c)")"
linux_size="$(megabytes "$(stat -c %s -- "$archive")")"
sed -E \
	-e "s/(Environ )[0-9]+(&nbsp;Mo)/\1$web_size\2/" \
	-e "s/(Archive de )[0-9]+(&nbsp;Mo)/\1$linux_size\2/" \
	"$page" > "$work/index.html"

mkdir -p "$site/telechargements"
rm -rf -- "${site:?}/jeu"
mv -- "$work/jeu" "$site/jeu"
mv -f -- "$work/$name" "$work/SHA256SUMS" "$site/telechargements/"
# Copie dans le fichier d'origine, pour garder ses droits.
cat -- "$work/index.html" > "$page"

echo "Site mis à jour : $site"
echo "  Web : $web_size Mo ; Linux : $linux_size Mo"

if [[ -n "$serve" ]]; then
	rm -rf -- "$work"
	echo "Site disponible sur http://localhost:$port (Ctrl+C pour arrêter)"
	exec python3 -m http.server "$port" --bind 127.0.0.1 --directory "$site"
fi
echo "Pour l'essayer : tools/build_website.sh --no-export --serve"
