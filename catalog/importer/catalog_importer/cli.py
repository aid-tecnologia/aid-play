"""CLI do importador: `python3 -m catalog.importer.cli`."""

from __future__ import annotations

import argparse
import io
import json
import sys
import urllib.request
import zipfile
from pathlib import Path

from .generate import generate
from .health import check_streams
from .parse import (
    Report,
    load_custom_streams,
    load_feeds,
    load_logos,
    load_blocked_streams,
    load_lookups,
    load_unhealthy_streams,
    merge_custom_streams,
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


def run(
    input_dir: Path,
    output: Path,
    invalid_streams: Path | None = None,
    blocked_streams: Path | None = None,
    custom_streams: Path | None = None,
) -> tuple[dict, Report]:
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
    unhealthy = load_unhealthy_streams(invalid_streams) if invalid_streams else {}
    if blocked_streams:
        unhealthy.update(load_blocked_streams(blocked_streams))
    valid_ids = {item["id"] for item in channels}
    streams = parse_streams(
        input_dir / "streams",
        report,
        valid_ids,
        unhealthy,
    )
    if custom_streams:
        custom = load_custom_streams(custom_streams, report)
        merge_custom_streams(streams, custom, valid_ids, report)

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


def _non_negative_int(value: str) -> int:
    try:
        number = int(value)
    except ValueError as exc:
        raise argparse.ArgumentTypeError("esperado um número inteiro") from exc
    if number < 0:
        raise argparse.ArgumentTypeError("deve ser >= 0")
    return number


def main(argv: list[str] | None = None) -> int:
    catalog_dir = Path(__file__).resolve().parents[2]
    parser = argparse.ArgumentParser(
        description="Importa o catálogo do IPTV-org para o AID Play",
        epilog=(
            "Sem subcomando, executa o importador. "
            "Para monitorar streams use: python3 -m catalog_importer.cli health --help"
        ),
    )
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=catalog_dir / "importer" / ".cache",
        help="Diretório com os CSVs e streams/*.m3u (baixados se ausentes)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=catalog_dir / "generated",
        help="Diretório de saída do catálogo gerado",
    )
    parser.add_argument("--no-fetch", action="store_true", help="Não baixar fontes ausentes")
    parser.add_argument(
        "--invalid-streams",
        type=Path,
        default=catalog_dir / "reports" / "invalid-streams.json",
        help="Relatório de saúde; fontes com falha permanente são descartadas",
    )
    parser.add_argument(
        "--blocked-streams",
        type=Path,
        default=catalog_dir / "curation" / "blocked-streams.json",
        help="Lista curada de URLs mortas que devem ser removidas",
    )
    parser.add_argument(
        "--custom-streams",
        type=Path,
        default=catalog_dir / "curation" / "custom-streams.json",
        help="Lista curada de streams próprios adicionados ao catálogo (ADR-010)",
    )

    commands = parser.add_subparsers(dest="command")
    health = commands.add_parser(
        "health",
        help="Verifica a disponibilidade dos streams e grava relatórios",
        description="Monitoramento de streams por amostragem (Fase 7).",
    )
    health.add_argument(
        "--input-dir",
        dest="health_input_dir",
        metavar="DIR",
        type=Path,
        default=catalog_dir / "generated",
        help="Diretório do catálogo gerado (padrão: catalog/generated)",
    )
    health.add_argument(
        "--output",
        dest="health_output",
        metavar="DIR",
        type=Path,
        default=catalog_dir / "reports",
        help="Diretório dos relatórios (padrão: catalog/reports)",
    )
    health.add_argument(
        "--sample",
        dest="health_sample",
        metavar="N",
        type=_non_negative_int,
        help="Streams verificados por país (padrão: 5)",
    )
    health.add_argument(
        "--all",
        dest="health_all",
        action="store_true",
        help="Verificar todos os streams (ignora --sample)",
    )
    health.add_argument(
        "--timeout",
        dest="health_timeout",
        metavar="SECONDS",
        type=float,
        default=8.0,
        help="Timeout por request (s)",
    )
    health.add_argument(
        "--delay",
        dest="health_delay",
        metavar="SECONDS",
        type=float,
        default=0.25,
        help="Pausa entre requests (s)",
    )

    args = parser.parse_args(sys.argv[1:] if argv is None else argv)

    if args.command == "health":
        sample = None if args.health_all else (
            args.health_sample if args.health_sample is not None else 5
        )
        summary = check_streams(
            args.health_input_dir,
            args.health_output,
            sample_per_country=sample,
            timeout=args.health_timeout,
            delay=args.health_delay,
        )
        print(json.dumps(summary, indent=2, ensure_ascii=False, sort_keys=True))
        return 0

    if not args.no_fetch:
        ensure_sources(args.input_dir)

    manifest, report = run(
        args.input_dir,
        args.output,
        args.invalid_streams,
        args.blocked_streams,
        args.custom_streams,
    )
    print(json.dumps({"version": manifest["version"], "counts": manifest["counts"], "report": report.to_dict()}, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
