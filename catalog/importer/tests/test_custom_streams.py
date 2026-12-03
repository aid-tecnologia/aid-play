"""Testes da curadoria de streams próprios (ADR-010)."""

from __future__ import annotations

import gzip
import json
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path

from catalog_importer.generate import generate
from catalog_importer.parse import (
    Report,
    load_custom_streams,
    load_feeds,
    load_logos,
    load_lookups,
    merge_custom_streams,
    parse_channels,
    parse_streams,
)

FIXTURES = Path(__file__).parent / "fixtures"
NOW = datetime(2026, 12, 3, tzinfo=timezone.utc)


def _read(path: Path) -> dict | list:
    with gzip.open(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def _write(path: Path, data: object) -> Path:
    path.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    return path


class LoadCustomStreamsTests(unittest.TestCase):
    def test_entradas_validas_recebem_padrao_do_m3u(self) -> None:
        # Sem name/feed/format: name assume o channelId, feed assume "main"
        # e o formato é inferido da URL (mesma convenção do parse_m3u).
        with tempfile.TemporaryDirectory() as tmp:
            path = _write(
                Path(tmp) / "custom.json",
                [{"channelId": "Globo.br", "url": "https://example.invalid/g.m3u8"}],
            )
            report = Report()
            streams = load_custom_streams(path, report)
            self.assertEqual(
                streams,
                [
                    {
                        "id": "Globo.br@main",
                        "channelId": "Globo.br",
                        "name": "Globo.br",
                        "url": "https://example.invalid/g.m3u8",
                        "format": "hls",
                    }
                ],
            )
            self.assertEqual(report.custom_streams, 0)

    def test_arquivo_ausente_eh_inofensivo(self) -> None:
        self.assertEqual(load_custom_streams(Path("/nada/custom.json"), Report()), [])

    def test_entradas_invalidas_sao_rejeitadas(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = _write(
                Path(tmp) / "custom.json",
                [
                    {"channelId": "Globo.br", "url": "ftp://example.invalid/g.m3u8"},
                    {"channelId": "SemPonto", "url": "https://example.invalid/x.m3u8"},
                    {"channelId": "Globo.br"},
                    "https://example.invalid/solto.m3u8",
                ],
            )
            report = Report()
            self.assertEqual(load_custom_streams(path, report), [])
            self.assertEqual(report.reasons["custom_invalid"], 4)

    def test_conteudo_ilegivel_ou_fora_de_esquema(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            quebrado = Path(tmp) / "quebrado.json"
            quebrado.write_text("{ não sou json", encoding="utf-8")
            report = Report()
            self.assertEqual(load_custom_streams(quebrado, report), [])
            self.assertEqual(report.reasons["custom_invalid"], 1)

            objeto = _write(Path(tmp) / "objeto.json", {"channelId": "Globo.br"})
            report = Report()
            self.assertEqual(load_custom_streams(objeto, report), [])
            self.assertEqual(report.reasons["custom_invalid"], 1)


class MergeCustomStreamsTests(unittest.TestCase):
    def setUp(self) -> None:
        self.report = Report()
        self.channels, _ = parse_channels(FIXTURES, self.report)
        self.valid_ids = {item["id"] for item in self.channels}
        self.streams = parse_streams(FIXTURES / "streams", self.report, self.valid_ids)

    def test_canal_desconhecido_e_duplicata_sao_rejeitados(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            custom = load_custom_streams(
                _write(
                    Path(tmp) / "custom.json",
                    [
                        # Mesma URL do stream do IPTV-org: duplicata.
                        {"channelId": "Globo.br", "url": "https://example.invalid/globo.m3u8"},
                        # Canal que não existe em channels.csv.
                        {"channelId": "Fantasma.br", "url": "https://example.invalid/f.m3u8"},
                        # Fallback legítimo para o mesmo canal.
                        {"channelId": "Globo.br", "url": "https://example.invalid/globo-alt.m3u8"},
                    ],
                ),
                self.report,
            )
            merge_custom_streams(self.streams, custom, self.valid_ids, self.report)

        self.assertEqual(self.report.custom_streams, 1)
        self.assertEqual(self.report.reasons["custom_duplicate"], 1)
        self.assertEqual(self.report.reasons["custom_unknown_channel"], 1)
        self.assertEqual(
            [s["url"] for s in self.streams if s["channelId"] == "Globo.br"],
            ["https://example.invalid/globo.m3u8", "https://example.invalid/globo-alt.m3u8"],
        )

    def test_curados_passam_pelo_pipeline_de_geracao(self) -> None:
        # O stream do canal substituído (Old.br) é reatribuído ao canônico
        # Globo.br (ADR-001), como qualquer outro stream. O canal encerrado
        # (Closed.uk) permanece inativo mesmo com stream curado: curadoria
        # não ressuscita canal que o IPTV-org considera fechado.
        with tempfile.TemporaryDirectory() as tmp:
            custom = load_custom_streams(
                _write(
                    Path(tmp) / "custom.json",
                    [
                        {"channelId": "Old.br", "url": "https://example.invalid/old-curado.m3u8"},
                        {"channelId": "Closed.uk", "url": "https://example.invalid/closed.m3u8"},
                    ],
                ),
                self.report,
            )
            merge_custom_streams(self.streams, custom, self.valid_ids, self.report)
            generate(
                output=Path(tmp),
                channels=self.channels,
                streams=self.streams,
                aliases={"Old.br": "Globo.br"},
                lookups=load_lookups(FIXTURES),
                logos=[],
                report=self.report,
                now=NOW,
            )

            br = _read(Path(tmp) / "streams" / "br.json.gz")
            globos = [s["url"] for s in br if s["channelId"] == "Globo.br"]
            self.assertIn("https://example.invalid/old-curado.m3u8", globos)

            # O stream do canal encerrado é publicado (mesmo comportamento de
            # uma fonte do IPTV-org), mas o canal segue indisponível no app.
            uk_streams = _read(Path(tmp) / "streams" / "uk.json.gz")
            self.assertEqual(
                [s["url"] for s in uk_streams],
                ["https://example.invalid/closed.m3u8"],
            )
            gb = _read(Path(tmp) / "channels" / "gb.json.gz")
            self.assertEqual([c["active"] for c in gb], [False])

            relatorio = _read(Path(tmp) / "validation-report.json.gz")
            self.assertEqual(relatorio["customStreams"], 2)


if __name__ == "__main__":
    unittest.main()
