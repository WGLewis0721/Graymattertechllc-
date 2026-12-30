#!/usr/bin/env python3
"""Style audit for the editorial patch.

Counts the things the patch calls defects: pink or blue hex colors, capsule
(pill) shapes, circle checkboxes, and colors, fonts or radii hardcoded outside
YearOS/DesignSystem. Run from the yearos folder:  python3 scripts/style-audit.py
Exit code is 1 when any defect is found, so CI can enforce it.
"""
import colorsys, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = ["YearOS", "YearOSWidgets", "YearOSCore/Sources", "Themes"]
DESIGN_SYSTEM = (os.path.join("YearOS", "DesignSystem") + os.sep, os.path.join("YearOSWidgets", "WidgetDesign.swift"))
HEX = re.compile(r"#([0-9A-Fa-f]{6})([0-9A-Fa-f]{2})?\b")

def files():
    for base in SOURCES:
        for dirpath, _, names in os.walk(os.path.join(ROOT, base)):
            for n in names:
                if n.endswith((".swift", ".json")):
                    yield os.path.relpath(os.path.join(dirpath, n), ROOT)

def hue_family(hex6):
    r, g, b = (int(hex6[i:i + 2], 16) / 255 for i in (0, 2, 4))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    deg = h * 360
    if s < 0.28 or l < 0.12 or l > 0.92:
        return None
    if 290 <= deg <= 345:
        return "pink"
    if 175 <= deg <= 265:
        return "blue"
    if 75 <= deg <= 170 and s > 0.35:
        return "green/mint"
    return None

CHECKS = [
    ("capsule shape", re.compile(r"Capsule\(|\.capsule\b")),
    ("circle checkbox symbol", re.compile(r'"(checkmark\.circle(\.fill)?|circle)"')),
    ("Circle() shape", re.compile(r"\bCircle\(\)")),
]
OUTSIDE_DS = [
    ("hardcoded color", re.compile(r"Color\((hex|red):|Color\.(red|blue|green|pink|purple|orange|yellow|mint|teal|indigo|cyan|brown)\b|NSColor\.system")),
    ("hardcoded font", re.compile(r"(?<!\w)\.font\(\.(system|title\d?|headline|subheadline|body|caption2?|largeTitle|callout|footnote)\b|Font\.system\(")),
    ("rounded corner > 2", re.compile(r"cornerRadius: ([3-9]|[1-9]\d)")),
]

def main():
    findings = []
    for path in files():
        text = open(os.path.join(ROOT, path), encoding="utf-8").read()
        for lineno, line in enumerate(text.splitlines(), 1):
            if "style-audit: allow" in line:
                continue
            for m in HEX.finditer(line):
                fam = hue_family(m.group(1))
                if fam:
                    findings.append((fam + " hex", path, lineno, m.group(0)))
            if path.endswith(".swift"):
                for name, rx in CHECKS:
                    if rx.search(line):
                        findings.append((name, path, lineno, line.strip()[:90]))
                if not path.startswith(DESIGN_SYSTEM):
                    for name, rx in OUTSIDE_DS:
                        if rx.search(line):
                            findings.append((name + " outside DesignSystem", path, lineno, line.strip()[:90]))
    summary = {}
    for kind, *_ in findings:
        summary[kind] = summary.get(kind, 0) + 1
    verbose = "-v" in sys.argv
    for kind, path, lineno, snippet in findings:
        if verbose:
            print(f"{kind:40} {path}:{lineno}  {snippet}")
    print("Style audit summary")
    for kind in sorted(summary):
        print(f"  {kind:40} {summary[kind]}")
    if not findings:
        print("  no defects found")
    return 1 if findings else 0

if __name__ == "__main__":
    sys.exit(main())
