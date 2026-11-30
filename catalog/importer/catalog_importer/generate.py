"""Geração do catálogo versionado: manifest + chunks por país."""

from __future__ import annotations

import gzip
import hashlib
import json
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .parse import Report, resolve_alias


def _canonical(data: Any) -> str:
    return json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def _digest(data: Any) -> str:
    return hashlib.sha256(_canonical(data).encode("utf-8")).hexdigest()


def _write_plain_json(path: Path, data: Any) -> None:
    """O manifest é texto simples: o app precisa lê-lo antes de saber dos chunks."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(_canonical(data) + "\n", encoding="utf-8")


def _write_json(path: Path, data: Any) -> bytes:
    """Escreve um chunk compactado em gzip, com mtime fixo para ser determinístico."""
    path.parent.mkdir(parents=True, exist_ok=True)
    content = gzip.compress(_canonical(data).encode("utf-8"), mtime=0)
    path.write_bytes(content)
    return content


def build_payloads(
    channels: list[dict],
    streams: list[dict],
    aliases: dict[str, str],
    lookups: tuple[list[dict], list[dict], list[dict]],
    logos: list[dict],
    report: Report,
    stamp: str,
) -> tuple[dict[str, Any], dict[str, list[dict]]]:
    countries, languages, categories = lookups
    valid_ids = {channel["id"] for channel in channels}

    canonical_streams: list[dict] = []
    active_ids: set[str] = set()
    used_ids: set[str] = set()
    for stream in streams:
        channel_id = resolve_alias(stream["channelId"], aliases)
        if channel_id not in valid_ids:
            report.reject("unresolved_alias")
            continue
        feed = stream["id"].split("@", 1)[1] if "@" in stream["id"] else "main"
        stream_id = f"{channel_id}@{feed}"
        if stream_id in used_ids:
            # Várias fontes do mesmo canal podem compartilhar o rótulo de feed
            # (ex.: ESPN.br@SD em duas URLs). ID repetido faz o SQLite do app
            # descartar uma das fontes no fallback automático.
            suffix = hashlib.sha1(stream["url"].encode("utf-8")).hexdigest()[:8]
            stream_id = f"{stream_id}-{suffix}"
        used_ids.add(stream_id)
        stream = {
            "id": stream_id,
            "channelId": channel_id,
            "name": stream["name"],
            "url": stream["url"],
            "format": stream["format"],
        }
        canonical_streams.append(stream)
        active_ids.add(channel_id)

    channels_by_country: dict[str, list[dict]] = defaultdict(list)
    streams_by_country: dict[str, list[dict]] = defaultdict(list)

    for channel in channels:
        is_active = channel["active"] and channel["id"] in active_ids
        channel["active"] = is_active
        channel["lastChecked"] = stamp if is_active else None
        channels_by_country[channel["country"]].append(channel)

    for stream in canonical_streams:
        country = stream["channelId"].split(".")[-1].lower()
        streams_by_country[country].append(stream)

    for group in channels_by_country.values():
        group.sort(key=lambda item: item["id"])
    for group in streams_by_country.values():
        group.sort(key=lambda item: (item["channelId"], item["url"]))

    payloads: dict[str, Any] = {
        "countries.json": countries,
        "languages.json": languages,
        "categories.json": categories,
        "logos.json": logos,
        "aliases.json": aliases,
        "validation-report.json": report.to_dict(),
        "streams.json": {
            "total": len(canonical_streams),
            "byCountry": {cc: len(items) for cc, items in sorted(streams_by_country.items())},
        },
    }

    chunks: dict[str, list[dict]] = {"channels": channels_by_country, "streams": streams_by_country}
    for kind, groups in chunks.items():
        for country, items in groups.items():
            payloads[f"{kind}/{country}.json"] = items

    return payloads, chunks


def generate(
    *,
    output: Path,
    channels: list[dict],
    streams: list[dict],
    aliases: dict[str, str],
    lookups: tuple[list[dict], list[dict], list[dict]],
    logos: list[dict],
    report: Report,
    now: datetime | None = None,
) -> dict:
    now = now or datetime.now(timezone.utc)
    stamp = now.strftime("%Y-%m-%dT%H:%M:%SZ")

    payloads, chunks = build_payloads(
        channels, streams, aliases, lookups, logos, report, stamp
    )
    version = _digest(payloads)[:16]

    checksums: dict[str, str] = {}
    for relative, payload in payloads.items():
        content = _write_json(output / f"{relative}.gz", payload)
        checksums[f"{relative}.gz"] = hashlib.sha256(content).hexdigest()
    manifest = {
        "version": version,
        "generatedAt": stamp,
        "encoding": "gzip",
        "format": "application/json",
        "source": {
            "database": "iptv-org/database@master",
            "playlists": "iptv-org/iptv@master",
        },
        "counts": {
            "channels": len(channels),
            "streams": sum(len(items) for items in chunks["streams"].values()),
            "countries": len(chunks["channels"]),
            "aliases": len(aliases),
        },
        "chunks": [
            {
                "kind": kind,
                "country": country,
                "path": f"{kind}/{country}.json.gz",
                "count": len(items),
                "checksum": checksums[f"{kind}/{country}.json.gz"],
            }
            for kind, groups in chunks.items()
            for country, items in sorted(groups.items())
        ],
        "checksums": checksums,
    }
    _write_plain_json(output / "manifest.json", manifest)
    return manifest
