#!/usr/bin/env python3
"""Prépare un dossier de radios pour l'autoradio du jeu.

Usage : tools/build_radios.py [dossier]      (par défaut ../DeathructionRacing_radio)

Convertit les MP4 et M4A en MP3, à côté des originaux, qui restent intacts. Écrit ensuite
radios.json : une radio pour les morceaux du dossier, et une par sous-dossier. À relancer
après un ajout : les noms, fréquences et ordres déjà choisis sont gardés.
Demande ffmpeg.
"""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

FILE = "radios.json"
MOVIES = {".mp4", ".m4a"}
BITRATE = "192k"
ROOT_TITLE = "Radio Perso"
# Celles du jeu, à laisser libres (MHz).
GAME_FREQUENCIES = [88.4, 92.1, 98.7, 104.0, 107.3]
FIRST_CHOICES = [95.5, 90.2, 101.3, 106.0, 93.8, 97.1, 99.9, 102.6]


def songs(folder: Path, extensions: set[str]) -> list[Path]:
    found = [path for path in folder.rglob("*")
             if path.is_file() and path.suffix.lower() in extensions
             and not any(part.startswith(".") for part in path.relative_to(folder).parts)]
    return sorted(found, key=lambda path: str(path).lower())


def convert(source: Path) -> bool:
    """Un MP3 déjà présent est gardé tel quel."""
    target = source.with_suffix(".mp3")
    if target.exists():
        print(f"  déjà là    {target.name}")
        return True
    # Un fichier inachevé ne doit pas passer pour un morceau.
    draft = target.with_name(target.name + ".part")
    result = subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", f"file:{source}", "-map", "0:a:0",
         "-vn", "-c:a", "libmp3lame", "-b:a", BITRATE, "-f", "mp3", f"file:{draft}"],
        capture_output=True, text=True)
    if result.returncode != 0:
        draft.unlink(missing_ok=True)
        print(f"  ÉCHEC      {source.name} : {result.stderr.strip()[:200]}", file=sys.stderr)
        return False
    os.replace(draft, target)
    print(f"  converti   {target.name}")
    return True


def load(path: Path) -> dict:
    if not path.exists():
        return {"radios": []}
    try:
        content = json.loads(path.read_text(encoding="utf-8-sig"))
    except ValueError as error:
        sys.exit(f"{path} contient une erreur, rien n'est changé : {error}")
    if not isinstance(content, dict) or not isinstance(content.get("radios"), list) \
            or not all(isinstance(radio, dict) and isinstance(radio.get("fichiers", []), list)
                       for radio in content["radios"]):
        sys.exit(f"{path} n'a pas la forme attendue, rien n'est changé.")
    return content


def free_frequency(radios: list[dict]) -> float:
    taken = {str(radio.get("frequence")) for radio in radios} | {str(f) for f in GAME_FREQUENCIES}
    others = [round(87.6 + step * 0.2, 1) for step in range(102)]
    return next((f for f in FIRST_CHOICES + others if str(f) not in taken), 108.0)


def update(content: dict, folder: Path) -> None:
    radios = content["radios"]
    for radio in radios:
        paths = [str(path) for path in radio.get("fichiers", [])]
        # Le MP3 remplace le MP4 dont il est tiré, à la même place.
        swapped = [str(Path(path).with_suffix(".mp3").as_posix())
                   if Path(path).suffix.lower() in MOVIES
                   and (folder / path).with_suffix(".mp3").exists() else path for path in paths]
        radio["fichiers"] = list(dict.fromkeys(swapped))
    known = {os.path.normpath(path) for radio in radios for path in radio["fichiers"]}
    for song in songs(folder, {".mp3"}):
        path = song.relative_to(folder)
        if os.path.normpath(path) in known:
            continue
        group = path.parts[0] if len(path.parts) > 1 else ""
        radio = next((r for r in radios if any(
            (Path(p).parts[0] if len(Path(p).parts) > 1 else "") == group
            for p in r["fichiers"])), None)
        if radio is None:
            title = group.replace("_", " ").strip().capitalize() if group else ROOT_TITLE
            radio = {"nom": title, "frequence": free_frequency(radios), "fichiers": []}
            radios.append(radio)
        radio["fichiers"].append(path.as_posix())


def main() -> int:
    arguments = sys.argv[1:]
    if len(arguments) > 1 or any(argument.startswith("-") for argument in arguments):
        print(__doc__)
        return 0 if arguments[0] in ("-h", "--help") else 2
    project = Path(__file__).resolve().parent.parent
    folder = Path(arguments[0]).resolve() if arguments else project.parent / "DeathructionRacing_radio"
    if not folder.is_dir():
        sys.exit(f"Dossier introuvable : {folder}")
    content = load(folder / FILE)
    movies = songs(folder, MOVIES)
    if movies and not shutil.which("ffmpeg"):
        sys.exit("ffmpeg est introuvable : installez-le pour convertir les MP4.")
    print(f"Conversion dans {folder}")
    failures = [movie for movie in movies if not convert(movie)]
    update(content, folder)
    draft = folder / (FILE + ".part")
    draft.write_text(json.dumps(content, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")
    os.replace(draft, folder / FILE)
    for radio in content["radios"]:
        print(f"♪ {radio.get('nom')}  {radio.get('frequence')} : {len(radio['fichiers'])} morceaux")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
