"""Render the checked rising-edge samples used in the README."""

import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LEFT, STEP = 85, 65


def waveform(rows, key, y):
    points = []
    for i, row in enumerate(rows):
        level = int(row[key])
        if level not in (0, 1):
            raise ValueError(f"Nonbinary {key}")
        height = y - level * 16
        points.append(f"M{LEFT} {height}" if i == 0 else f"V{height}")
        points.append(f"H{LEFT + (i + 1) * STEP}")
    return f'<path class="{key}" d="{" ".join(points)}"/>'


def render(rows):
    if [int(r["edge_ns"]) for r in rows] != [15, 25, 35, 45, 55]:
        raise ValueError("Expected five equally spaced samples after reset")
    lines = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="420" height="177" viewBox="0 0 420 177">',
        "<title>Registered outputs after rising edges from 15 to 55 ns</title>",
        """<style>
text{font:15px ui-monospace,Menlo,Consolas,monospace;fill:#18212c;text-anchor:middle}
.label{font:14px system-ui,sans-serif;fill:#525e6e;text-anchor:start}
.time{fill:#525e6e;font-size:13px}
.guide{stroke:#d1d9e0;stroke-width:1;stroke-dasharray:2 4}
path{fill:none;stroke-width:2.5;stroke-linejoin:round}
.borrow{stroke:#aa4400}.valid{stroke:#007567}
@media(prefers-color-scheme:dark){
text{fill:#f0f6fc}.label,.time{fill:#bac3ce}.guide{stroke:#404853}
.borrow{stroke:#ffa267}.valid{stroke:#61d6c4}}
</style>""",
    ]
    for y, label in [
        (19, "Edge (ns)"),
        (46, "Action"),
        (72, "Data"),
        (110, "Borrow"),
        (150, "Valid"),
    ]:
        lines.append(f'<text class="label" x="2" y="{y}">{label}</text>')
    for i, row in enumerate(rows):
        x = LEFT + i * STEP
        action = (
            {"0": "add", "1": "sub"}[row["issued"]] if row["enable"] == "1" else "hold"
        )
        lines.append(f'<path class="guide" d="M{x} 9V164"/>')
        lines.append(f'<text class="time" x="{x + 32}" y="19">{row["edge_ns"]}</text>')
        lines.append(f'<text x="{x + 32}" y="46">{action}</text>')
        lines.append(f'<text x="{x + 32}" y="72">{row["data"]}</text>')
    lines.extend(
        [waveform(rows, "borrow", 113), waveform(rows, "valid", 153), "</svg>"]
    )
    return "\n".join(lines)


if __name__ == "__main__":
    with (ROOT / "results/trace.csv").open(encoding="ascii") as stream:
        print(render(list(csv.DictReader(stream))[1:6]))
