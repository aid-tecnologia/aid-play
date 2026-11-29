"""CLI do importador: `python3 -m catalog.importer.cli`."""

from __future__ import annotations

import argparse
import io
import json
import urllib.request
import zipfile
from pathlib import Path

from .generate import generate
from .parse import (
    Report,
    load_feeds,
    load_logos,
    load_lookups,
    parse_channels,
    parse_streams,
)

DATABASE_RAW = "https://raw.githubusercontent.com/iptv-org/database/master/data/"
PLAYLIST_ZIP = "https://github.com/iptv-org/iptv/archive/refs/heads/master.zip"
DATA_FILES = (
    "blocklist.csv",
    "categories.csv",
    "channels.csv",
    "cities.csv",
    "countries.csv",
    "feeds.csv",
    "languages.csv",
    "logos.csv",
    "regions.csv",
)


def _download(url: str, target: Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(url, timeout=120) as response:  # noqa: S310 - URL fixa
        target.write_bytes(response.read())


def ensure_sources(cache: Path) -> None:
    """Baixa CSVs e playlists apenas quando ausentes."""
    cache.mkdir(parents=True, exist_ok=True)
    for name in DATA_FILES:
        if not (cache / name).exists():
            _download(DATABASE_RAW + name, cache / name)

    streams_dir = cache / "streams"
    if not streams_dir.exists() or not any(streams_dir.glob("*.m3u")):
        with urllib.request.urlopen(PLAYLIST_ZIP, timeout=180) as response:  # noqa: S310
            archive = zipfile.ZipFile(io.BytesIO(response.read()))
        for member in archive.namelist():
            if member.startswith("iptv-master/streams/") and member.endswith(".m3u"):
                target = streams_dir / Path(member).name
                target.write_bytes(archive.read(member))


def run(input_dir: Path, output: Path) -> tuple[dict, Report]:
    report = Report()
    countries, languages, categories = load_lookups(input_dir)
    logos, primary_logos = load_logos(input_dir)
    feed_languages = load_feeds(input_dir)

    channels, aliases = parse_channels(
        input_dir,
        report,
        feed_languages=feed_languages,
        primary_logos=primary_logos,
    )
    streams = parse_streams(input_dir / "streams", report, {item["id"] for item in channels})

    manifest = generate(
        output=output,
        channels=channels,
        streams=streams,
        aliases=aliases,
        lookups=(countries, languages, categories),
        logos=logos,
        report=report,
    )
    return manifest, report


def main() -> int:
    parser = argparse.ArgumentParser(description="Importa o catálogo do IPTV-org para o AID Play")
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=Path(__file__).resolve().parents[1] / ".cache",
        help="Diretório com os CSVs e streams/*.m3u (baixados se ausentes)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path(__file__).resolve().parents[2] / "generated",
        help="Diretório de saída do catálogo gerado",
    )
    parser.add_argument("--no-fetch", action="store_true", help="Não baixar fontes ausentes")
    args = parser.parse_args()

    if not args.no_fetch:
        ensure_sources(args.input_dir)

    manifest, report = run(args.input_dir, args.output)
    print(json.dumps({"version": manifest["version"], "counts": manifest["counts"], "report": report.to_dict()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
