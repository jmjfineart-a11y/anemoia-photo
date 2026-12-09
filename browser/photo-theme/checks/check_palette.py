#!/usr/bin/env python3
"""Check Anemoia Photo's literal color roles before attempting a native build."""
from __future__ import annotations
import argparse
import json
import re
from pathlib import Path

TEAL = "#A1E2E0"
AMBER = "#F3A33A"
SAT = re.compile(r"#[0-9A-Fa-f]{6}\Z")
DEFAULT = Path(__file__).resolve().parents[1] / "files/crates/ui-egui/src/anemoia-photo.theme.json"


def luminance(hex_value: str) -> float:
    if not SAT.fullmatch(hex_value):
        raise ValueError(f"not an opaque RGB literal: {hex_value!r}")
    channels = [int(hex_value[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return sum(weight * (channel / 12.92 if channel <= .04045
                         else ((channel + .055) / 1.055) ** 2.4)
               for weight, channel in zip((.2126, .7152, .0722), channels))


def ratio(foreground: str, background: str) -> float:
    a, b = sorted((luminance(foreground), luminance(background)))
    return (b + .05) / (a + .05)


def check_palette(path: Path) -> None:
    palette = json.loads(path.read_text(encoding="utf-8"))
    assert palette["schema"] == "craft-design-theme"
    assert palette["id"] == "craft.anemoia-photo"
    assert palette["variants"] == "both"
    assert palette["shape"]["edge"] == "flat"
    assert palette["seeds"]["accent"] == TEAL
    for name in ("dark", "light"):
        colors = palette[name]
        assert colors["accent.strong"] == AMBER, name
        assert colors["accent.solid" if name == "dark" else "accent.soft"] == TEAL, name
        assert colors["line.divider"] == colors["surface.panel"], name

        checks: list[tuple[str, str, float]] = []
        for bg in (
            "surface.background", "surface.chrome", "surface.panel", "surface.raised",
            "surface.sunken", "surface.control", "state.hover", "state.pressed"
        ):
            checks += [(role, bg, 4.5) for role in
                       ("text.normal", "text.muted", "text.faint", "accent.text")]
            checks += [(role, bg, 3.0) for role in ("line.focus", "accent.border")]
        checks += [("text.on_strong", role, 4.5) for role in
                   ("accent.strong", "accent.strong_hover", "accent.strong_pressed")]
        checks += [("text.on_accent", role, 4.5) for role in
                   ("accent.solid", "accent.hover", "accent.pressed")]
        checks += [
            ("text.normal", "accent.soft", 4.5), ("accent.on_soft", "accent.soft", 4.5),
            ("text.normal", "state.text_selection", 4.5),
            ("text.on_selected", "state.selected", 4.5),
            ("text.on_selected", "state.selected_hover", 4.5),
            ("accent.text", "accent.soft", 3.0),
            ("text.normal", "state.selected", 4.5),
        ]
        result = [(ratio(colors[fg], colors[bg]), target, fg, bg) for fg, bg, target in checks]
        fails = [f"{fg} on {bg}: {value:.2f}:1 (need {target}:1)"
                 for value, target, fg, bg in result if value < target]
        if fails:
            raise AssertionError(f"{name}:\n" + "\n".join(fails))
        lowest = min(x[0] for x in result if x[1] == 4.5)
        print(f"{name.title()}: {len(result)} role pairs passed. Lowest text contrast {lowest:.2f}:1.")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("theme", nargs="?", type=Path, default=DEFAULT)
    check_palette(parser.parse_args().theme)


if __name__ == "__main__":
    main()
