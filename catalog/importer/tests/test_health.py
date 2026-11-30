"""Testes do monitoramento de streams — atividades 7.1 a 7.3."""

from __future__ import annotations

import contextlib
import gzip
import io
import json
import tempfile
import unittest
import urllib.error
from pathlib import Path
from typing import Any
from unittest.mock import patch

from catalog_importer import cli
from catalog_importer.health import check_streams
from catalog_importer.parse import Report

PLAYLIST = b"#EXTM3U\n#EXT-X-VERSION:3\n#EXTINF:10,canal\nseg.ts\n"


class FakeResponse:
    """Resposta mínima compatível com o objeto retornado por urlopen."""

    def __init__(self, status: int = 200, body: bytes = PLAYLIST) -> None:
        self.status = status
        self._body = body
        self.closed = False

    def getcode(self) -> int:
        return self.status

    def read(self, size: int = -1) -> bytes:
        return self._body[:size] if size >= 0 else self._body

    def close(self) -> None:
        self.closed = True

    def __enter__(self) -> FakeResponse:
        return self

    def __exit__(self, *_exc: object) -> bool:
        self.close()
        return False


class FakeOpener:
    """Mapa URL -> resposta/exceção, registrando Range/timeout de cada chamada."""

    def __init__(self, outcomes: dict[str, Any]) -> None:
        self.outcomes = outcomes
        self.calls: list[dict[str, Any]] = []

    def __call__(self, request: Any, timeout: float | None = None) -> Any:
        url = request.full_url
        self.calls.append(
            {"url": url, "range": request.get_header("Range"), "timeout": timeout}
        )
        outcome = self.outcomes[url]
        if isinstance(outcome, BaseException):
            raise outcome
        return outcome


def _stream(cc: str, number: int, *, url: str | None = None, fmt: str = "hls") -> dict:
    return {
        "id": f"Canal{cc}{number}@SD",
        "channelId": f"Canal{cc}.{cc}",
        "name": f"Canal {number}",
        "url": url or f"https://example.invalid/{cc}/{number}.m3u8",
        "format": fmt,
    }


def _catalog(root: Path, by_country: dict[str, list[dict]]) -> Path:
    generated = root / "generated"
    chunks = []
    for cc, streams in sorted(by_country.items()):
        relative = f"streams/{cc}.json.gz"
        target = generated / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(gzip.compress(json.dumps(streams).encode("utf-8"), mtime=0))
        chunks.append(
            {"kind": "streams", "country": cc, "path": relative, "count": len(streams)}
        )
    manifest = {"version": "teste", "chunks": chunks}
    (generated / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
    return generated


class HealthTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.output = self.root / "reports"

    def _reports(self) -> tuple[dict, list]:
        summary = json.loads((self.output / "stream-health.json").read_text(encoding="utf-8"))
        invalid = json.loads((self.output / "invalid-streams.json").read_text(encoding="utf-8"))
        return summary, invalid

    def test_ok_com_range_e_timeout_injetado(self) -> None:
        stream = _stream("br", 1)
        generated = _catalog(self.root, {"br": [stream]})
        opener = FakeOpener({stream["url"]: FakeResponse()})

        summary = check_streams(
            generated, self.output, sample_per_country=5, timeout=3.5, delay=0, urlopen_fn=opener
        )

        self.assertEqual((summary["total"], summary["ok"], summary["failures"]), (1, 1, 0))
        self.assertEqual(summary["limits"], {"timeoutSeconds": 3.5, "delaySeconds": 0})
        self.assertEqual(summary["reasons"], dict.fromkeys(
            ("http_error", "timeout", "network_error", "invalid_playlist"), 0
        ))
        self.assertEqual(self._reports()[1], [])
        self.assertEqual(len(opener.calls), 1)
        self.assertEqual(opener.calls[0]["range"], "bytes=0-1023")
        self.assertEqual(opener.calls[0]["timeout"], 3.5)

    def test_http_error_status_e_excecao(self) -> None:
        first, second = _stream("br", 1), _stream("br", 2)
        generated = _catalog(self.root, {"br": [first, second]})
        opener = FakeOpener(
            {
                first["url"]: urllib.error.HTTPError(first["url"], 404, "Not Found", {}, None),
                second["url"]: FakeResponse(status=503, body=b"indisponivel"),
            }
        )

        summary = check_streams(generated, self.output, delay=0, urlopen_fn=opener)
        _, invalid = self._reports()

        self.assertEqual(summary["failures"], 2)
        self.assertEqual(summary["reasons"]["http_error"], 2)
        self.assertEqual(summary["httpStatuses"], {"404": 1, "503": 1})
        self.assertEqual(self._reports()[0], summary)
        self.assertEqual([item["reason"] for item in invalid], ["http_error", "http_error"])
        self.assertEqual(
            set(invalid[0]), {"url", "channelId", "reason", "checkedAt"}
        )
        self.assertEqual(invalid[0]["url"], first["url"])
        self.assertEqual(invalid[0]["channelId"], first["channelId"])

    def test_timeout_network_error_e_playlist_invalida(self) -> None:
        streams = [_stream("us", index) for index in range(3)]
        generated = _catalog(self.root, {"us": streams})
        opener = FakeOpener(
            {
                streams[0]["url"]: TimeoutError("tempo esgotado"),
                streams[1]["url"]: urllib.error.URLError("sem rede"),
                streams[2]["url"]: FakeResponse(body=b"conteudo sem cabecalho M3U8"),
            }
        )

        summary = check_streams(generated, self.output, delay=0, urlopen_fn=opener)
        _, invalid = self._reports()

        self.assertEqual(summary["ok"], 0)
        self.assertEqual(summary["reasons"], {
            "http_error": 0,
            "timeout": 1,
            "network_error": 1,
            "invalid_playlist": 1,
        })
        # O relatório é ordenado por URL, não por motivo.
        self.assertEqual([item["reason"] for item in invalid], [
            "timeout", "network_error", "invalid_playlist"
        ])
        for item in invalid:
            self.assertRegex(item["checkedAt"], r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$")

    def test_playlist_invalida_por_formato_m3u8_e_conteudo_valido(self) -> None:
        playlist = _stream("br", 1)
        raw = _stream("br", 2, fmt="raw", url="https://example.invalid/br/2.ts")
        generated = _catalog(self.root, {"br": [playlist, raw]})
        opener = FakeOpener(
            {
                playlist["url"]: FakeResponse(body=b"#EXTM3U\n"),
                raw["url"]: FakeResponse(body=b"bytes de video"),
            }
        )

        check_streams(generated, self.output, delay=0, urlopen_fn=opener)
        self.assertEqual(self._reports()[0]["ok"], 2)
        self.assertEqual(self._reports()[1], [])

    def test_urllib_error_de_timeout_e_classificado_como_timeout(self) -> None:
        stream = _stream("br", 1)
        generated = _catalog(self.root, {"br": [stream]})
        opener = FakeOpener(
            {stream["url"]: urllib.error.URLError(TimeoutError("lento"))}
        )

        summary = check_streams(generated, self.output, delay=0, urlopen_fn=opener)
        self.assertEqual(summary["reasons"]["timeout"], 1)
        self.assertEqual(self._reports()[1][0]["reason"], "timeout")

    def test_deduplicacao_de_url_entre_paises_e_dentro_do_pais(self) -> None:
        shared = "https://example.invalid/shared/index.m3u8"
        br = [
            _stream("br", 1, url=shared),
            _stream("br", 2, url=shared),
            _stream("br", 3),
        ]
        us = [_stream("us", 1, url=shared), _stream("us", 2)]
        generated = _catalog(self.root, {"us": us, "br": br})
        opener = FakeOpener(
            {item["url"]: FakeResponse() for group in (br, us) for item in group}
        )

        summary = check_streams(
            generated, self.output, sample_per_country=None, delay=0, urlopen_fn=opener
        )

        urls = [call["url"] for call in opener.calls]
        self.assertEqual(len(urls), len(set(urls)))
        self.assertEqual(set(urls), {shared, br[2]["url"], us[1]["url"]})
        self.assertEqual((summary["total"], summary["ok"]), (3, 3))
        self.assertEqual(summary["sample"], {"mode": "all", "perCountry": None, "countries": 2})

    def test_amostragem_deterministica_por_pais(self) -> None:
        br = [_stream("br", number, url=f"https://example.invalid/br/{6 - number}.m3u8")
              for number in range(7)]
        us = [_stream("us", 1)]
        generated = _catalog(self.root, {"br": br, "us": us})
        opener = FakeOpener(
            {item["url"]: FakeResponse() for group in (br, us) for item in group}
        )

        sampled = check_streams(generated, self.output, sample_per_country=2, delay=0, urlopen_fn=opener)
        self.assertEqual(
            [call["url"] for call in opener.calls],
            ["https://example.invalid/br/0.m3u8", "https://example.invalid/br/1.m3u8",
             "https://example.invalid/us/1.m3u8"],
        )
        self.assertEqual(sampled["sample"]["perCountry"], 2)
        self.assertEqual(sampled["total"], 3)

    def test_relatorios_nao_modificam_o_catalogo(self) -> None:
        stream = _stream("br", 1)
        generated = _catalog(self.root, {"br": [stream]})
        manifest = generated / "manifest.json"
        chunk = generated / "streams" / "br.json.gz"
        before = (manifest.read_bytes(), chunk.read_bytes())
        opener = FakeOpener({stream["url"]: FakeResponse()})

        check_streams(generated, self.output, sample_per_country=0, delay=0, urlopen_fn=opener)

        self.assertEqual((manifest.read_bytes(), chunk.read_bytes()), before)
        self.assertEqual(opener.calls, [])
        summary, invalid = self._reports()
        self.assertEqual((summary["total"], summary["failures"]), (0, 0))
        self.assertEqual(invalid, [])
        self.assertEqual(summary["sample"]["countries"], 0)

    def test_parametros_invalidos(self) -> None:
        generated = _catalog(self.root, {"br": [_stream("br", 1)]})
        with self.assertRaises(ValueError):
            check_streams(generated, self.output, sample_per_country=-1)
        with self.assertRaises(ValueError):
            check_streams(generated, self.output, timeout=0)
        with self.assertRaises(ValueError):
            check_streams(generated, self.output, delay=-1)


class CliTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)

    def _run(self, argv: list[str]) -> int:
        with contextlib.redirect_stdout(io.StringIO()):
            return cli.main(argv)

    def test_subcomando_health_encaminha_opcoes(self) -> None:
        generated = self.root / "generated"
        output = self.root / "reports"
        with patch.object(cli, "check_streams", return_value={"total": 0}) as mocked:
            code = self._run([
                "health", "--input-dir", str(generated), "--output", str(output),
                "--sample", "7", "--timeout", "4", "--delay", "0",
            ])
        self.assertEqual(code, 0)
        mocked.assert_called_once_with(
            generated, output, sample_per_country=7, timeout=4.0, delay=0.0
        )

    def test_subcomando_all_e_default_do_importador(self) -> None:
        with patch.object(cli, "check_streams", return_value={"total": 0}) as mocked:
            self._run(["health", "--all", "--sample", "1", "--delay", "0"])
        self.assertIsNone(mocked.call_args.kwargs["sample_per_country"])

        with patch.object(cli, "ensure_sources") as ensure, patch.object(
            cli, "run", return_value=({"version": "abc", "counts": {}}, Report())
        ) as run:
            self._run(["--no-fetch", "--input-dir", str(self.root), "--output", str(self.root)])
        ensure.assert_not_called()
        self.assertEqual(run.call_count, 1)


if __name__ == "__main__":
    unittest.main()
