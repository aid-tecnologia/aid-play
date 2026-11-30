"""Monitoramento de disponibilidade dos streams publicados (Fase 7).

Este módulo **somente lê** ``catalog/generated`` e **somente escreve** em
``catalog/reports``. Os chunks gzip e o manifest não são alterados: isso evita
churn de versão do catálogo (ADR-002). A atualização de ``active`` e
``lastChecked`` continua sendo feita pelo importador normal
(``python3 -m catalog_importer.cli``), que roda no workflow ``catalog.yml``.
"""

from __future__ import annotations

import gzip
import http.client
import json
import socket
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Callable

DEFAULT_SAMPLE = 5
DEFAULT_TIMEOUT = 8.0
DEFAULT_DELAY = 0.25
RANGE_HEADER = "bytes=0-1023"
USER_AGENT = "aid-play-stream-health/1.0"
PLAYLIST_FORMATS = {"hls", "m3u", "m3u8", "playlist"}
FAILURE_REASONS = ("http_error", "timeout", "network_error", "invalid_playlist")
_READ_LIMIT = 4096

UrlOpenFn = Callable[..., Any]


def _utc_now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _read_json(path: Path) -> Any:
    """Lê JSON texto ou gzip (o manifest é texto; os chunks são gzip)."""
    raw = path.read_bytes()
    if raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    return json.loads(raw.decode("utf-8"))


def _write_json(path: Path, data: Any) -> None:
    """JSON canônico com newline final para diffs estáveis no Git."""
    path.parent.mkdir(parents=True, exist_ok=True)
    content = json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":")) + "\n"
    path.write_text(content, encoding="utf-8")


def _stream_chunks(input_dir: Path, manifest: dict) -> list[tuple[str, Path]]:
    """Descobre os chunks de streams a partir do manifest (com fallback por glob)."""
    streams_dir = (input_dir / "streams").resolve()
    chunks: set[tuple[str, Path]] = set()
    for entry in manifest.get("chunks") or []:
        if not isinstance(entry, dict) or entry.get("kind") != "streams":
            continue
        raw_path = str(entry.get("path") or "")
        path = (input_dir / raw_path).resolve()
        # Nunca aceita caminhos de outras pastas vindos de um manifest não confiável.
        if path.parent != streams_dir or path.suffix != ".gz":
            continue
        country = str(entry.get("country") or "").strip() or path.name[: -len(".json.gz")]
        chunks.add((country, path))
    if not chunks:
        for path in streams_dir.glob("*.json.gz"):
            chunks.add((path.name[: -len(".json.gz")], path.resolve()))
    return sorted(chunks, key=lambda item: item[0])


def _load_streams(input_dir: Path) -> list[tuple[str, dict]]:
    manifest = _read_json(input_dir / "manifest.json")
    if not isinstance(manifest, dict):
        raise ValueError("manifest.json deve conter um objeto JSON")
    streams: list[tuple[str, dict]] = []
    for country, path in _stream_chunks(input_dir, manifest):
        if not path.is_file():
            continue
        payload = _read_json(path)
        if not isinstance(payload, list):
            continue
        for item in payload:
            if isinstance(item, dict) and item.get("url"):
                streams.append((country, item))
    return streams


def _sample_streams(
    streams: list[tuple[str, dict]], sample_per_country: int | None
) -> list[tuple[str, dict]]:
    """Ordena por URL dentro de cada país e pega N, sem repetir URLs globalmente."""
    by_country: dict[str, list[tuple[str, dict]]] = defaultdict(list)
    for country, stream in streams:
        by_country[country].append((country, stream))

    selected: list[tuple[str, dict]] = []
    seen: set[str] = set()
    for country in sorted(by_country):
        group = sorted(
            by_country[country],
            key=lambda pair: (
                str(pair[1].get("url") or ""),
                str(pair[1].get("id") or ""),
                str(pair[1].get("channelId") or ""),
            ),
        )
        picked = 0
        for _, stream in group:
            if sample_per_country is not None and picked >= sample_per_country:
                break
            url = str(stream["url"])
            if url in seen:
                continue
            seen.add(url)
            selected.append((country, stream))
            picked += 1
    return selected


def _is_playlist(stream: dict) -> bool:
    fmt = str(stream.get("format") or "").lower()
    if fmt in PLAYLIST_FORMATS:
        return True
    url = str(stream.get("url") or "")
    return urllib.parse.urlsplit(url).path.lower().endswith((".m3u", ".m3u8"))


def _status_code(response: Any) -> int | None:
    status = getattr(response, "status", None)
    if status is None:
        getter = getattr(response, "getcode", None)
        status = getter() if callable(getter) else None
    try:
        return int(status) if status is not None else None
    except (TypeError, ValueError):
        return None


def _as_text(body: Any) -> str:
    if isinstance(body, bytes):
        return body.decode("utf-8", errors="replace")
    if isinstance(body, str):
        return body
    return str(body)


def _fetch(stream: dict, urlopen_fn: UrlOpenFn, timeout: float) -> tuple[str, int | None]:
    url = str(stream["url"])
    scheme = urllib.parse.urlsplit(url).scheme.lower()
    if scheme not in {"http", "https"}:
        return "network_error", None

    request = urllib.request.Request(
        url,
        headers={"Range": RANGE_HEADER, "User-Agent": USER_AGENT},
        method="GET",
    )
    response = urlopen_fn(request, timeout=timeout)
    try:
        status = _status_code(response)
        if status is not None and not 200 <= status < 300:
            return "http_error", status
        # Range é uma dica: servidores podem ignorá-la, então limitamos a leitura.
        text = _as_text(response.read(_READ_LIMIT)).upper()
        if _is_playlist(stream) and "#EXTM3U" not in text:
            return "invalid_playlist", status
        return "ok", status
    finally:
        close = getattr(response, "close", None)
        if callable(close):
            close()


def _check_one(
    stream: dict, urlopen_fn: UrlOpenFn, timeout: float
) -> tuple[str, int | None]:
    try:
        return _fetch(stream, urlopen_fn, timeout)
    except urllib.error.HTTPError as exc:
        close = getattr(exc, "close", None)
        if callable(close):
            close()
        return "http_error", exc.code
    except (TimeoutError, socket.timeout):
        return "timeout", None
    except urllib.error.URLError as exc:
        if isinstance(exc.reason, (TimeoutError, socket.timeout)):
            return "timeout", None
        return "network_error", None
    except (OSError, ValueError, http.client.HTTPException):
        return "network_error", None


def check_streams(
    input_dir: str | Path,
    output_dir: str | Path,
    sample_per_country: int | None = DEFAULT_SAMPLE,
    timeout: float = DEFAULT_TIMEOUT,
    delay: float = DEFAULT_DELAY,
    urlopen_fn: UrlOpenFn | None = None,
) -> dict:
    """Verifica streams amostrados e grava os relatórios em ``output_dir``.

    Args:
        input_dir: diretório do catálogo gerado (com ``manifest.json``).
        output_dir: diretório onde os relatórios são escritos.
        sample_per_country: streams por país (``None`` = todos, via ``--all``).
        timeout: timeout por requisição, em segundos.
        delay: pausa mínima entre requisições, em segundos (rate limit).
        urlopen_fn: substituto injetável de ``urllib.request.urlopen`` para testes.

    Returns:
        O dicionário de resumo gravado em ``stream-health.json``.

    O catálogo de entrada nunca é modificado; ``active``/``lastChecked`` são
    atualizados pelo importador normal, não por este monitoramento.
    """
    if sample_per_country is not None and sample_per_country < 0:
        raise ValueError("sample_per_country deve ser >= 0 ou None (todos)")
    if timeout <= 0:
        raise ValueError("timeout deve ser > 0")
    if delay < 0:
        raise ValueError("delay deve ser >= 0")

    input_path = Path(input_dir)
    output_path = Path(output_dir)
    opener = urlopen_fn or urllib.request.urlopen
    streams = _load_streams(input_path)
    selected = _sample_streams(streams, sample_per_country)

    checked: set[str] = set()
    attempts = 0
    ok = 0
    reason_counts: dict[str, int] = {reason: 0 for reason in FAILURE_REASONS}
    status_counts: dict[str, int] = {}
    by_country: dict[str, dict[str, int]] = defaultdict(
        lambda: {"total": 0, "ok": 0, "failures": 0}
    )
    invalid: list[dict] = []

    for country, stream in selected:
        url = str(stream["url"])
        if url in checked:
            continue
        if attempts and delay > 0:
            time.sleep(delay)
        attempts += 1
        checked.add(url)

        reason, status = _check_one(stream, opener, timeout)
        bucket = by_country[country]
        bucket["total"] += 1
        if reason == "ok":
            ok += 1
            bucket["ok"] += 1
            continue

        bucket["failures"] += 1
        reason_counts[reason] += 1
        if status is not None:
            key = str(status)
            status_counts[key] = status_counts.get(key, 0) + 1
        invalid.append(
            {
                "url": url,
                "channelId": str(stream.get("channelId") or ""),
                "reason": reason,
                "checkedAt": _utc_now(),
            }
        )

    total = len(checked)
    failures = total - ok
    summary = {
        "generatedAt": _utc_now(),
        "sample": {
            "mode": "all" if sample_per_country is None else "sample",
            "perCountry": sample_per_country,
            "countries": len(by_country),
        },
        "limits": {"timeoutSeconds": timeout, "delaySeconds": delay},
        "total": total,
        "ok": ok,
        "failures": failures,
        "reasons": reason_counts,
        "httpStatuses": status_counts,
        "byCountry": {cc: by_country[cc] for cc in sorted(by_country)},
    }

    invalid.sort(key=lambda item: (item["url"], item["channelId"], item["reason"]))
    _write_json(output_path / "stream-health.json", summary)
    _write_json(output_path / "invalid-streams.json", invalid)
    return summary
