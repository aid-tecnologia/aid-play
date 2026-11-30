"""Testes do importador — validação objetiva das atividades 1.1 a 1.11."""

from __future__ import annotations

import gzip
import hashlib
import json
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path

from catalog_importer.generate import _digest, generate
from catalog_importer.parse import (
    Report,
    load_feeds,
    load_logos,
    load_blocked_streams,
    load_lookups,
    load_unhealthy_streams,
    parse_channels,
    parse_streams,
    resolve_alias,
)

FIXTURES = Path(__file__).parent / "fixtures"
NOW = datetime(2026, 11, 29, tzinfo=timezone.utc)


def _read(path: Path) -> dict | list:
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def _build(output: Path, extra_streams: list[dict] | None = None) -> tuple[dict, Report]:
    report = Report()
    countries, languages, categories = load_lookups(FIXTURES)
    logos, primary_logos = load_logos(FIXTURES)
    channels, aliases = parse_channels(
        FIXTURES, report, feed_languages=load_feeds(FIXTURES), primary_logos=primary_logos
    )
    streams = parse_streams(FIXTURES / "streams", report, {item["id"] for item in channels})
    streams.extend(extra_streams or [])
    manifest = generate(
        output=output,
        channels=channels,
        streams=streams,
        aliases=aliases,
        lookups=(countries, languages, categories),
        logos=logos,
        report=report,
        now=NOW,
    )
    return manifest, report


class ParseTests(unittest.TestCase):
    def test_canais_validos_e_aliases(self) -> None:
        report = Report()
        channels, aliases = parse_channels(FIXTURES, report)
        self.assertEqual([c["id"] for c in channels], ["Globo.br", "Old.br", "Closed.uk"])
        self.assertEqual(aliases, {"Old.br": "Globo.br"})
        self.assertEqual(report.channels_read, 6)
        self.assertEqual(report.channels_valid, 3)
        self.assertEqual(report.channels_rejected, 3)
        self.assertEqual(report.blocklisted, 1)
        self.assertEqual(report.nsfw_skipped, 1)
        self.assertEqual(report.reasons["invalid_id_or_name"], 1)

    def test_streams_duplicados_e_invalidos_sao_rejeitados(self) -> None:
        report = Report()
        valid_ids = {item["id"] for item in parse_channels(FIXTURES, report)[0]}
        streams = parse_streams(FIXTURES / "streams", report, valid_ids)
        self.assertEqual(len(streams), 1)
        self.assertEqual(streams[0]["channelId"], "Globo.br")
        self.assertEqual(report.streams_read, 4)
        self.assertEqual(report.streams_valid, 1)
        self.assertEqual(report.streams_rejected, 3)

    def test_lista_curada_de_urls_mortas(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "blocked.json"
            path.write_text(
                json.dumps(["https://example.invalid/morta.m3u8", 123]),
                encoding="utf-8",
            )
            self.assertEqual(
                load_blocked_streams(path),
                {"https://example.invalid/morta.m3u8": "curated"},
            )

    def test_fontes_com_falha_permanente_sao_rejeitadas(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "br.m3u").write_text(
                "#EXTM3U\n"
                '#EXTINF:-1 tvg-id="Globo.br@SD",Globo SD quebrada\n'
                "https://example.invalid/404.m3u8\n"
                '#EXTINF:-1 tvg-id="Globo.br@HD",Globo HD timeout transitório\n'
                "https://example.invalid/timeout.m3u8\n",
                encoding="utf-8",
            )
            report_file = directory / "invalid-streams.json"
            report_file.write_text(
                json.dumps(
                    [
                        {"url": "https://example.invalid/404.m3u8", "reason": "http_error"},
                        {"url": "https://example.invalid/timeout.m3u8", "reason": "timeout"},
                    ]
                ),
                encoding="utf-8",
            )
            unhealthy = load_unhealthy_streams(report_file)
            self.assertEqual(list(unhealthy), ["https://example.invalid/404.m3u8"])

            report = Report()
            streams = parse_streams(directory, report, {"Globo.br"}, unhealthy)
            self.assertEqual([item["name"] for item in streams], ["Globo HD timeout transitório"])
            self.assertEqual(report.reasons["unhealthy_stream"], 1)

    def test_streams_geo_blocked_sao_rejeitados(self) -> None:
        # ADR-008: fonte com geobloqueio nunca deve virar "AO VIVO" no app.
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory / "br.m3u").write_text(
                "#EXTM3U\n"
                '#EXTINF:-1 tvg-id="Globo.br@SD",Globo SD [Geo-blocked]\n'
                "https://example.invalid/geo.m3u8\n"
                '#EXTINF:-1 tvg-id="Globo.br@HD",Globo HD\n'
                "https://example.invalid/hd.m3u8\n",
                encoding="utf-8",
            )
            report = Report()
            streams = parse_streams(directory, report, {"Globo.br"})
            self.assertEqual([item["name"] for item in streams], ["Globo HD"])
            self.assertEqual(report.reasons["geo_blocked"], 1)

    def test_resolucao_de_alias_com_ciclo(self) -> None:
        # Ciclos não têm canônico: o importador preserva o ID original para não corromper referências.
        aliases = {"A.tv": "B.tv", "B.tv": "A.tv"}
        self.assertEqual(resolve_alias("A.tv", aliases), "A.tv")
        self.assertEqual(resolve_alias("Old.br", {"Old.br": "Globo.br"}), "Globo.br")


class GenerateTests(unittest.TestCase):
    def test_manifest_chunks_checksum_e_disponibilidade(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp)
            manifest, _ = _build(output)

            self.assertRegex(manifest["version"], r"^[0-9a-f]{16}$")
            self.assertEqual(manifest["counts"]["channels"], 3)
            self.assertEqual(manifest["counts"]["streams"], 1)

            br = _read(output / "channels" / "br.json.gz")
            by_id = {channel["id"]: channel for channel in br}
            self.assertTrue(by_id["Globo.br"]["active"])
            self.assertFalse(by_id["Old.br"]["active"])
            self.assertIsNone(by_id["Old.br"]["lastChecked"])
            self.assertEqual(by_id["Globo.br"]["languages"], ["por"])
            self.assertEqual(by_id["Globo.br"]["logo"], "https://example.invalid/globo.png")

            for relative, checksum in manifest["checksums"].items():
                content = (output / relative).read_bytes()
                self.assertEqual(hashlib.sha256(content).hexdigest(), checksum, relative)
                self.assertIsNotNone(_read(output / relative))

    def test_ids_de_fontes_repetidos_sao_desambiguados(self) -> None:
        extra = [
            {"id": "Globo.br@SD", "channelId": "Globo.br", "name": "SD 1", "url": "https://example.invalid/a.m3u8", "format": "hls"},
            {"id": "Globo.br@SD", "channelId": "Globo.br", "name": "SD 2", "url": "https://example.invalid/b.m3u8", "format": "hls"},
        ]
        with tempfile.TemporaryDirectory() as tmp:
            _, _ = _build(Path(tmp), extra)
            streams = _read(Path(tmp) / "streams" / "br.json.gz")
            ids = [item["id"] for item in streams]
            self.assertEqual(len(streams), 3)
            self.assertEqual(len(ids), len(set(ids)))

    def test_alias_de_stream_e_versao_deterministica(self) -> None:
        extra = [
            {"id": "Old.br@SD", "channelId": "Old.br", "name": "Antigo", "url": "https://example.invalid/old.m3u8", "format": "hls"}
        ]
        with tempfile.TemporaryDirectory() as first, tempfile.TemporaryDirectory() as second:
            one, _ = _build(Path(first), extra)
            two, _ = _build(Path(second), extra)
            self.assertEqual(one["version"], two["version"])

            streams = _read(Path(first) / "streams" / "br.json.gz")
            self.assertTrue(all(item["channelId"] == "Globo.br" for item in streams))
            self.assertEqual(len(streams), 2)


if __name__ == "__main__":
    unittest.main()
