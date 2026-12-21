#!/usr/bin/env python3
"""Builds the Detail Caddy slate: six 15-second vertical cuts.

Each cut is a list of timed segments (Higgsfield shots, or black frames for cards)
plus timed overlays (captions, phone cards, photo card, end cards), all in output time.

Usage:
  TMP=/tmp/detail-caddy-build SHOTS=$TMP/hf python3 higgsfield/build_slate.py <outdir>

Expects in SHOTS:
  crew-s1.mp4, crew-s2.mp4, crew-s3.mp4   (Crew of One shots, 5 s each)
  a-kneel.mp4, b-owner.mp4, b-react.mp4   (new shots, 5 s each)
  c-result.mp4, c-hands.mp4, c-pour.mp4   (new shots, 5 s each)
  photo-before.png, photo-after.png       (same door panel, same angle)
Expects in TMP:
  crew.wav, conservator.wav               (placeholder sound from tools/make-sfx.py)
"""
import os
import subprocess
import sys

TMP = os.environ.get("TMP", "/tmp/detail-caddy-build")
SHOTS = os.environ.get("SHOTS", os.path.join(TMP, "hf"))
OUT = sys.argv[1] if len(sys.argv) > 1 else "."

SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
SANS_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
W, H, FPS = 1080, 1920, 30


# ---- segment helpers (output-time order) ----
def clip(name, start, dur):
    return {"kind": "clip", "name": name, "start": start, "dur": dur}


def black(dur):
    return {"kind": "black", "dur": dur}


# ---- overlay helpers (output-time windows) ----
def box(x, y, w, h, color, a, b, fill=True):
    return {"kind": "box", "x": x, "y": y, "w": w, "h": h, "color": color,
            "a": a, "b": b, "fill": fill}


def text(s, font, size, color, x, y, a, b):
    return {"kind": "text", "s": s, "font": font, "size": size, "color": color,
            "x": x, "y": y, "a": a, "b": b}


def photo(name, x, y, a, b):
    return {"kind": "photo", "name": name, "x": x, "y": y, "a": a, "b": b}


# ---- reusable cards ----
def caption(s, a, b):
    return [
        box(0, 1480, W, 440, "black@0.4", a, b),
        text(s, SERIF, 60, "white", "(w-text_w)/2", 1610, a, b),
    ]


def checklist_card(a, b, done_count=12, total=13, jambs_done=False):
    """Phone card: 'Detail Caddy' checklist with the last step highlighted."""
    ops = [
        box(70, 170, 940, 560, "white@0.95", a, b),
        text("Detail Caddy", SANS, 36, "0x6b6b6b", 110, 205, a, b),
        text("Rear detail", SANS_B, 52, "0x22211f", 110, 250, a, b),
        text(f"{done_count} of {total}", SANS_B, 52, "0x22211f", "(w-text_w-110)", 250, a, b),
        text("✓  Wheels and tires", SANS, 38, "0x3b4a40", 110, 340, a, b),
        text("✓  Glass, inside and out", SANS, 38, "0x3b4a40", 110, 392, a, b),
        text("✓  Tire dressing", SANS, 38, "0x3b4a40", 110, 444, a, b),
        text("✓  9 more steps", SANS, 38, "0x3b4a40", 110, 496, a, b),
    ]
    if jambs_done:
        ops += [
            box(120, 545, 840, 80, "0xd6eedf@1", a, b),
            text("✓  Door jambs, front and rear", SANS, 40, "0x1f5a3a", 150, 565, a, b),
        ]
    else:
        ops += [
            box(120, 545, 840, 80, "0xf6e7b0@1", a, b),
            text("☐  Door jambs, front and rear", SANS, 40, "0x22211f", 150, 565, a, b),
        ]
    return ops


def job_done_card(a, b):
    return [
        box(70, 170, 940, 560, "white@0.95", a, b),
        text("Detail Caddy", SANS, 36, "0x6b6b6b", 110, 205, a, b),
        text("Rear detail", SANS_B, 52, "0x22211f", 110, 250, a, b),
        text("13 of 13", SANS_B, 52, "0x22211f", "(w-text_w-110)", 250, a, b),
        text("Job done", SANS_B, 110, "0x1f7a4d", "(w-text_w)/2", 380, a, b),
        text("All 13 steps checked", SANS, 40, "0x3b4a40", "(w-text_w)/2", 560, a, b),
    ]


def end_card(a, b, closing, dim="black@0.8"):
    return [
        box(0, 0, W, H, dim, a, b),
        text("Detail Caddy", SANS_B, 120, "white", "(w-text_w)/2", 760, a, b),
        text(closing, SERIF, 52, "white", "(w-text_w)/2", 940, a, b),
    ]


def photo_card(a, b):
    return [
        box(60, 380, 960, 860, "white@0.96", a, b),
        text("Detail Caddy", SANS, 40, "0x6b6b6b", 100, 410, a, b),
        photo("photo-before.png", 90, 480, a, b),
        photo("photo-after.png", 570, 480, a, b),
        text("BEFORE", SANS_B, 34, "0x555555", 90, 1060, a, b),
        text("AFTER", SANS_B, 34, "0x555555", 570, 1060, a, b),
        text("Before and after, from the same angle.", SERIF, 46, "0x22211f",
             "(w-text_w)/2", 1140, a, b),
    ]


def calc_card(a, b):
    return [
        box(70, 170, 940, 560, "white@0.95", a, b),
        text("Detail Caddy · Dilution", SANS, 36, "0x6b6b6b", 110, 205, a, b),
        text("Concentrate", SANS, 40, "0x3b4a40", 110, 275, a, b),
        text("40 mL", SANS_B, 120, "0x22211f", 110, 325, a, b),
        text("Water", SANS, 40, "0x3b4a40", 110, 480, a, b),
        text("360 mL", SANS_B, 120, "0x22211f", 110, 530, a, b),
        text("Example figures from a sample label. Not a recommendation.", SANS, 26,
             "0x6b6b6b", 110, 690, a, b),
    ]


# ---- the six cuts ----
def cut_a1():
    segs = [clip("crew-s1.mp4", 0, 3.75), clip("crew-s2.mp4", 0, 3.75),
            clip("a-kneel.mp4", 0, 3.75), clip("crew-s3.mp4", 0, 3.75)]
    ops = checklist_card(3.75, 7.5, 12, 13, jambs_done=False)
    ops += job_done_card(11.25, 13)
    ops += end_card(13, 15, "Nobody else checks the last step.")
    return segs, ops


def cut_a2():
    segs = [clip("crew-s2.mp4", 0, 3.75), clip("crew-s1.mp4", 0, 3.75),
            clip("a-kneel.mp4", 0, 3.75), clip("crew-s3.mp4", 0, 3.75)]
    ops = checklist_card(0, 3.75, 12, 13, jambs_done=False)
    ops += job_done_card(11.25, 13)
    ops += end_card(13, 15, "One line left. Not anymore.")
    return segs, ops


def cut_b1():
    segs = [clip("b-owner.mp4", 0, 4), black(4), clip("b-react.mp4", 0, 4), black(3)]
    ops = photo_card(4, 8)
    ops += end_card(12, 15, "Show the change, from the same angle.", dim="black@1")
    return segs, ops


def cut_b2():
    segs = [black(4), clip("b-owner.mp4", 0, 4), clip("b-react.mp4", 0, 4), black(3)]
    ops = photo_card(0, 4)
    ops += end_card(12, 15, "Show the change, from the same angle.", dim="black@1")
    return segs, ops


def cut_c1():
    segs = [clip("c-result.mp4", 0, 5), clip("c-hands.mp4", 0, 5),
            clip("c-pour.mp4", 0, 2.5), black(2.5)]
    ops = caption("Start with the result.", 0, 5)
    ops += calc_card(5, 10)
    ops += end_card(12.5, 15, "Know the mix before you pour.", dim="black@1")
    return segs, ops


def cut_c2():
    segs = [clip("c-hands.mp4", 0, 5), clip("c-pour.mp4", 0, 5),
            clip("c-result.mp4", 0, 5)]
    ops = calc_card(0, 5)
    ops += [
        box(0, 1480, W, 440, "black@0.4", 12, 15),
        text("Mixed from the label,", SERIF, 60, "white", "(w-text_w)/2", 1580, 12, 15),
        text("not from memory.", SERIF, 60, "white", "(w-text_w)/2", 1670, 12, 15),
    ]
    return segs, ops


CUTS = {
    "concept-a-one-step-left.mp4": (cut_a1, "crew.wav"),
    "concept-a2-cold-open.mp4": (cut_a2, "crew.wav"),
    "concept-b-same-angle.mp4": (cut_b1, "crew.wav"),
    "concept-b2-photos-first.mp4": (cut_b2, "crew.wav"),
    "concept-c-start-with-result.mp4": (cut_c1, "conservator.wav"),
    "concept-c2-chronological.mp4": (cut_c2, "conservator.wav"),
}


def build(name, make, sfx):
    segs, ops = make()
    inputs = []  # (args list, key)
    input_index = {}

    def add_input(key, args):
        if key not in input_index:
            input_index[key] = len(inputs)
            inputs.append(args)
        return input_index[key]

    stmts = []
    labels = []
    for i, s in enumerate(segs):
        lab = f"s{i}"
        if s["kind"] == "clip":
            idx = add_input(s["name"], ["-i", os.path.join(SHOTS, s["name"])])
            stmts.append(
                f"[{idx}:v]trim=start={s['start']}:duration={s['dur']},setpts=PTS-STARTPTS,"
                f"fps={FPS},scale={W}:{H}:force_original_aspect_ratio=increase,"
                f"crop={W}:{H},format=yuv420p[{lab}]")
        else:
            stmts.append(
                f"color=c=black:s={W}x{H}:r={FPS}:d={s['dur']},format=yuv420p[{lab}]")
        labels.append(f"[{lab}]")
    stmts.append("".join(labels) + f"concat=n={len(segs)}:v=1:a=0[vbase]")

    cur = "vbase"
    n = 0
    for o in ops:
        nxt = f"v{n}"
        n += 1
        if o["kind"] == "box":
            f = (f"drawbox=x={o['x']}:y={o['y']}:w={o['w']}:h={o['h']}:color={o['color']}:"
                 f"t={'fill' if o['fill'] else 3}:enable='between(t,{o['a']},{o['b']})'")
            stmts.append(f"[{cur}]{f}[{nxt}]")
        elif o["kind"] == "text":
            s = o["s"].replace("'", "’")
            f = (f"drawtext=fontfile={o['font']}:text='{s}':fontsize={o['size']}:"
                 f"fontcolor={o['color']}:x={o['x']}:y={o['y']}:"
                 f"enable='between(t,{o['a']},{o['b']})'")
            stmts.append(f"[{cur}]{f}[{nxt}]")
        elif o["kind"] == "photo":
            pidx = add_input("photo:" + o["name"],
                             ["-loop", "1", "-t", "15", "-i", os.path.join(SHOTS, o["name"])])
            ph = f"p{n}"
            stmts.append(f"[{pidx}:v]scale=420:558,format=rgba[{ph}]")
            stmts.append(f"[{cur}][{ph}]overlay=x={o['x']}:y={o['y']}:"
                         f"enable='between(t,{o['a']},{o['b']})'[{nxt}]")
        cur = nxt
    stmts.append(f"[{cur}]null[vout]")

    aidx = add_input("audio:" + sfx, ["-i", os.path.join(TMP, sfx)])
    args = ["ffmpeg", "-y", "-loglevel", "error"]
    for a in inputs:
        args += a
    args += ["-filter_complex", ";".join(stmts),
             "-map", "[vout]", "-map", f"{aidx}:a", "-t", "15",
             "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
             "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart",
             os.path.join(OUT, name)]
    subprocess.run(args, check=True)
    print("built", name)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, (make, sfx) in CUTS.items():
        build(name, make, sfx)
