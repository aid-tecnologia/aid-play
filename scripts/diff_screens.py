#!/usr/bin/env python3
"""Diff automatizado spec ↔ captura (item 6 do plano de pixel-perfect).

Compara cada captura do app em `docs/product/screenshots/aid_play_<tela>.png`
com a prévia do protótipo em `specs/<spec>/screen.png`, normalizando pela
largura e gerando um relatório com score de similaridade.

Score: média absoluta por canal (0–255) convertida em similaridade
`100 * (1 - mae/255)`, mais a fração de pixels com diferença ≤ tolerância.
Não é paridade pixel a pixel (dados dinâmicos e assets divergem), mas dá um
número objetivo e comparável entre rodadas.

Uso:
    python3 scripts/diff_screens.py [--tolerance 24]

Requer Pillow (`pip3 install pillow`).
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parent.parent
CAPTURES = ROOT / "docs/product/screenshots"
SPECS = ROOT / "specs"
REPORT = CAPTURES / "diff-report.md"

# Exceções conhecidas: a referência da spec está corrompida (mostra outra
# tela) — registradas na auditoria, mantidas no relatório com ressalva.
KNOWN_BAD_REFERENCES = {
    "aid_play_category_details": "spec mostra a tela de onboarding, não a categoria",
}


def score(capture: Image.Image, reference: Image.Image, tolerance: int) -> tuple[float, float]:
    """(similaridade %, % de pixels dentro da tolerância)."""
    width = min(capture.width, reference.width)
    a = capture.resize((width, int(capture.height * width / capture.width)))
    b = reference.resize((width, int(reference.height * width / reference.width)))
    height = min(a.height, b.height)
    a = a.crop((0, 0, width, height)).convert("RGB")
    b = b.crop((0, 0, width, height)).convert("RGB")

    diff = ImageChops.difference(a, b)
    histogram = diff.convert("L").histogram()
    total = sum(histogram)
    mae = sum(value * count for value, count in enumerate(histogram)) / total
    within = sum(histogram[: tolerance + 1]) / total
    return 100 * (1 - mae / 255), 100 * within


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tolerance", type=int, default=24)
    args = parser.parse_args()

    rows: list[tuple[str, float, float, str]] = []
    for capture_path in sorted(CAPTURES.glob("aid_play_*.png")):
        spec_dir = SPECS / capture_path.stem
        reference_path = spec_dir / "screen.png"
        if not reference_path.exists():
            rows.append((capture_path.stem, 0.0, 0.0, "⚠️ sem referência"))
            continue
        capture = Image.open(capture_path)
        reference = Image.open(reference_path)
        similarity, within = score(capture, reference, args.tolerance)
        note = KNOWN_BAD_REFERENCES.get(capture_path.stem, "")
        flag = "🔴 referência inválida" if note else (
            "🟢" if within > 70 else ("🟡" if within > 45 else "🔴")
        )
        rows.append(
            (
                capture_path.stem,
                similarity,
                within,
                f"{flag} {note}".strip(),
            )
        )

    lines = [
        "# Diff spec ↔ captura",
        "",
        f"Gerado por `scripts/diff_screens.py` (tolerância ≤ {args.tolerance}/255).",
        "",
        "| Spec | Similaridade | Pixels na tolerância | Nota |",
        "|---|---|---|---|",
    ]
    for name, similarity, within, note in rows:
        lines.append(
            f"| `{name}` | {similarity:.1f}% | {within:.1f}% | {note or '—'} |"
        )

    scores = [row[1] for row in rows if "sem referência" not in row[3]]
    if scores:
        lines += [
            "",
            f"**Média de similaridade:** {sum(scores) / len(scores):.1f}%",
            "",
            "Score alto não equivale a pixel-perfect: dados dinâmicos (catálogo,",
            "notas, histórico) e assets ausentes pesam no diff. Use o número para",
            "comparar evolução entre rodadas, não como veredito absoluto.",
        ]

    REPORT.write_text("\n".join(lines) + "\n")
    print(f"Relatório: {REPORT}")
    for line in lines[6:]:
        print(line)


if __name__ == "__main__":
    main()
