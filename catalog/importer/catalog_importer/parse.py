"""Leitura, normalização e validação dos dados do IPTV-org.

Fontes:
- https://github.com/iptv-org/database  (channels.csv, feeds.csv, logos.csv, ...)
- https://github.com/iptv-org/iptv      (streams/*.m3u)
"""

from __future__ import annotations

import csv
import json
import re
from dataclasses import dataclass, field
from pathlib import Path
from typing import Iterable

CHANNEL_ID_RE = re.compile(r"^[A-Za-z0-9_\-]+\.[A-Za-z]{2,3}$")
EXTINF_RE = re.compile(r'#EXTINF:-?\d+\s+(?:([^,]*?)\s*)?,(.*)$')
ATTR_RE = re.compile(r'(\w[\w-]*)="([^"]*)"')
# Falhas de rede/timeout podem ser transitórias; 4xx e playlist inválida não.
PERMANENT_FAILURE_REASONS = {"http_error", "invalid_playlist"}


@dataclass
class Report:
    """Contadores de validação — usado como entregável da atividade 1.4."""

    channels_read: int = 0
    channels_valid: int = 0
    channels_rejected: int = 0
    blocklisted: int = 0
    nsfw_skipped: int = 0
    streams_read: int = 0
    streams_valid: int = 0
    streams_rejected: int = 0
    aliases_found: int = 0
    custom_streams: int = 0
    reasons: dict[str, int] = field(default_factory=dict)

    def reject(self, reason: str) -> None:
        self.reasons[reason] = self.reasons.get(reason, 0) + 1

    def to_dict(self) -> dict:
        return {
            "channelsRead": self.channels_read,
            "channelsValid": self.channels_valid,
            "channelsRejected": self.channels_rejected,
            "blocklisted": self.blocklisted,
            "nsfwSkipped": self.nsfw_skipped,
            "streamsRead": self.streams_read,
            "streamsValid": self.streams_valid,
            "streamsRejected": self.streams_rejected,
            "aliasesFound": self.aliases_found,
            "customStreams": self.custom_streams,
            "reasons": dict(sorted(self.reasons.items())),
        }


def read_csv(path: Path) -> list[dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def _split(value: str | None) -> list[str]:
    if not value:
        return []
    return [item.strip() for item in value.split(";") if item.strip()]


def load_blocklist(source: Path, report: Report) -> dict[str, str]:
    if not (source / "blocklist.csv").exists():
        return {}
    return {row["channel"].strip(): row.get("reason", "") for row in read_csv(source / "blocklist.csv")}


def load_lookups(source: Path) -> tuple[list[dict], list[dict], list[dict]]:
    """Retorna (countries, languages, categories) normalizados."""
    countries = [
        {
            "code": row["code"].lower(),
            "name": row["name"],
            "languages": _split(row.get("languages")),
            "flag": row.get("flag", ""),
        }
        for row in read_csv(source / "countries.csv")
        if row.get("code")
    ]

    languages: list[dict] = []
    for row in read_csv(source / "languages.csv"):
        code = row.get("code") or row.get("id")
        name = row.get("name") or row.get("english") or code
        if code:
            languages.append({"code": code, "name": name})

    categories = [
        {"id": row["id"], "name": row.get("name", row["id"]), "description": row.get("description", "")}
        for row in read_csv(source / "categories.csv")
        if row.get("id")
    ]
    return countries, languages, categories


def load_logos(source: Path) -> tuple[list[dict], dict[str, str]]:
    """Retorna (todos os logos, logo principal por canal)."""
    rows = [
        {
            "channel": row.get("channel", ""),
            "feed": row.get("feed", ""),
            "url": row.get("url", ""),
            "format": row.get("format", ""),
        }
        for row in read_csv(source / "logos.csv")
        if row.get("url", "").startswith(("http://", "https://"))
    ]
    primary: dict[str, str] = {}
    for row in rows:
        if row["channel"] and (row["feed"] == "" or row["feed"] not in primary):
            primary.setdefault(row["channel"], row["url"])
    return rows, primary


def load_feeds(source: Path) -> dict[str, set[str]]:
    languages: dict[str, set[str]] = {}
    for row in read_csv(source / "feeds.csv"):
        channel = row.get("channel", "")
        if channel:
            languages.setdefault(channel, set()).update(_split(row.get("languages")))
    return languages


def parse_channels(
    source: Path,
    report: Report,
    *,
    feed_languages: dict[str, set[str]] | None = None,
    primary_logos: dict[str, str] | None = None,
) -> tuple[list[dict], dict[str, str]]:
    """Normaliza canais e extrai aliases (`replaced_by` → ADR-001)."""
    feed_languages = feed_languages or {}
    primary_logos = primary_logos or {}
    blocklist = load_blocklist(source, report)
    channels: list[dict] = []
    aliases: dict[str, str] = {}

    for row in read_csv(source / "channels.csv"):
        report.channels_read += 1
        channel_id = (row.get("id") or "").strip()
        name = (row.get("name") or "").strip()

        if not CHANNEL_ID_RE.match(channel_id) or not name:
            report.channels_rejected += 1
            report.reject("invalid_id_or_name")
            continue
        if channel_id in blocklist:
            report.channels_rejected += 1
            report.blocklisted += 1
            report.reject("blocklisted")
            continue
        if (row.get("is_nsfw") or "").upper() == "TRUE":
            report.channels_rejected += 1
            report.nsfw_skipped += 1
            report.reject("nsfw")
            continue

        replaced_by = (row.get("replaced_by") or "").strip()
        if replaced_by:
            aliases[channel_id] = replaced_by
            report.aliases_found += 1

        closed = bool((row.get("closed") or "").strip())
        country = (row.get("country") or "").strip().lower()
        languages = sorted(feed_languages.get(channel_id, set()))
        channels.append(
            {
                "id": channel_id,
                "name": name,
                "altNames": _split(row.get("alt_names")),
                "country": country or "unknown",
                "languages": languages,
                "categories": _split(row.get("categories")),
                "logo": primary_logos.get(channel_id, ""),
                "website": (row.get("website") or "").strip(),
                "nsfw": False,
                "active": not closed,
                "deprecated": bool(replaced_by),
                "replacedBy": replaced_by,
                "network": (row.get("network") or "").strip(),
            }
        )
        report.channels_valid += 1

    return channels, aliases


def parse_m3u(path: Path, report: Report) -> list[dict]:
    """Extrai streams de um arquivo M3U, associando-os ao channel_id canônico."""
    streams: list[dict] = []
    current: tuple[str, str] | None = None

    with path.open("r", encoding="utf-8-sig", errors="replace") as handle:
        for raw in handle:
            line = raw.strip()
            if not line:
                continue
            if line.startswith("#EXTINF:"):
                match = EXTINF_RE.match(line)
                if not match:
                    current = None
                    continue
                attrs = dict(ATTR_RE.findall(match.group(1) or ""))
                stream_id = attrs.get("tvg-id", "")
                display_name = (match.group(2) or "").strip()
                if "@" in stream_id:
                    channel_id, feed = stream_id.split("@", 1)
                else:
                    channel_id, feed = stream_id, "main"
                current = (channel_id.strip(), display_name or channel_id.strip())
                continue
            if line.startswith("#") or current is None:
                continue

            report.streams_read += 1
            channel_id, display_name = current
            current = None
            if not CHANNEL_ID_RE.match(channel_id) or not line.startswith(("http://", "https://")):
                report.streams_rejected += 1
                report.reject("invalid_stream")
                continue
            streams.append(
                {
                    "id": f"{channel_id}@{feed}" if feed else channel_id,
                    "channelId": channel_id,
                    "name": display_name,
                    "url": line,
                    "format": "hls" if ".m3u8" in line.lower() else "unknown",
                }
            )

    return streams


def load_unhealthy_streams(path: Path) -> dict[str, str]:
    """URLs com falha permanente no último relatório de saúde (ADR-002)."""
    if not path.is_file():
        return {}
    try:
        items = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    if not isinstance(items, list):
        return {}
    return {
        str(item["url"]): str(item.get("reason") or "")
        for item in items
        if isinstance(item, dict)
        and item.get("url")
        and item.get("reason") in PERMANENT_FAILURE_REASONS
    }


def load_blocked_streams(path: Path) -> dict[str, str]:
    """Lista curada de URLs mortas/indisponíveis (curadoria manual)."""
    if not path.is_file():
        return {}
    try:
        items = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    if not isinstance(items, list):
        return {}
    return {str(url): "curated" for url in items if isinstance(url, str) and url}


def load_custom_streams(path: Path, report: Report) -> list[dict]:
    """Streams curados manualmente (`curation/custom-streams.json` — ADR-010).

    Cada entrada é um objeto com `channelId` e `url` obrigatórios e
    `name`/`feed`/`format` opcionais. O formato é inferido da URL e o feed,
    quando ausente, é `main` (mesma convenção do parse_m3u). Entradas
    inválidas são contabilizadas em `custom_invalid` e descartadas; canal
    desconhecido e duplicidade são verificados na mesclagem.
    """
    if not path.is_file():
        return []
    try:
        items = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        report.reject("custom_invalid")
        return []
    if not isinstance(items, list):
        report.reject("custom_invalid")
        return []

    streams: list[dict] = []
    for item in items:
        if not isinstance(item, dict):
            report.reject("custom_invalid")
            continue
        channel_id = str(item.get("channelId") or "").strip()
        url = str(item.get("url") or "").strip()
        if not CHANNEL_ID_RE.match(channel_id) or not url.startswith(("http://", "https://")):
            report.reject("custom_invalid")
            continue
        feed = str(item.get("feed") or "main").strip() or "main"
        streams.append(
            {
                "id": f"{channel_id}@{feed}",
                "channelId": channel_id,
                "name": str(item.get("name") or "").strip() or channel_id,
                "url": url,
                "format": str(item.get("format") or "").strip()
                or ("hls" if ".m3u8" in url.lower() else "unknown"),
            }
        )
    return streams


def merge_custom_streams(
    streams: list[dict],
    custom: list[dict],
    valid_ids: set[str],
    report: Report,
) -> None:
    """Mescla streams curados aos do IPTV-org, in place (ADR-010).

    Regras: o canal precisa existir em `channels.csv` (o `channelId` é o
    identificador canônico de ADR-001) e a URL não pode repetir uma fonte
    já aceita — streams curados servem de fallback do player (ADR-005),
    não de duplicata.
    """
    seen: set[tuple[str, str]] = {(s["channelId"], s["url"]) for s in streams}
    for stream in custom:
        if stream["channelId"] not in valid_ids:
            report.reject("custom_unknown_channel")
            continue
        key = (stream["channelId"], stream["url"])
        if key in seen:
            report.reject("custom_duplicate")
            continue
        seen.add(key)
        streams.append(stream)
        report.custom_streams += 1


def parse_streams(
    m3u_dir: Path,
    report: Report,
    valid_ids: set[str],
    unhealthy: dict[str, str] | None = None,
) -> list[dict]:
    """Lê M3Us e remove duplicados, canais inválidos e streams com falha permanente."""
    seen: set[tuple[str, str]] = set()
    result: list[dict] = []
    for path in sorted(m3u_dir.glob("*.m3u")):
        for stream in parse_m3u(path, report):
            if stream["channelId"] not in valid_ids:
                report.streams_rejected += 1
                report.reject("unknown_channel")
                continue
            # ADR-008: não publicar fontes com geobloqueio conhecido — elas
            # aparecem como "AO VIVO" no app, mas nunca reproduzem.
            if "geo-block" in stream["name"].lower() or "geoblock" in stream["name"].lower():
                report.streams_rejected += 1
                report.reject("geo_blocked")
                continue
            if unhealthy and stream["url"] in unhealthy:
                report.streams_rejected += 1
                report.reject("unhealthy_stream")
                continue
            key = (stream["channelId"], stream["url"])
            if key in seen:
                report.streams_rejected += 1
                report.reject("duplicate")
                continue
            seen.add(key)
            result.append(stream)
            report.streams_valid += 1
    return result


def resolve_alias(channel_id: str, aliases: dict[str, str]) -> str:
    """Resolve correntes de renomeação com proteção contra ciclos (ADR-001)."""
    seen: set[str] = set()
    current = channel_id
    while current in aliases and current not in seen:
        seen.add(current)
        current = aliases[current]
    return current
