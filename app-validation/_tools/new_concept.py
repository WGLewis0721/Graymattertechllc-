"""Stamp a new private concept record from the ICM template."""
from pathlib import Path
import argparse, re, shutil
p = argparse.ArgumentParser()
p.add_argument("slug")
args = p.parse_args()
if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", args.slug):
    p.error("Use lowercase kebab-case slug")
root = Path(__file__).resolve().parents[1]
shelf = root / "concepts"
shelf.mkdir(exist_ok=True)
if any(x.name.casefold() == args.slug.casefold() for x in shelf.iterdir()):
    p.error("Concept already exists (case-insensitive); refusing overwrite")
dst = shelf / args.slug
shutil.copytree(root / "_templates" / "concept", dst)
for stage in sorted(dst.glob("[0-9][0-9]_*")):
    (stage / "output").mkdir(exist_ok=True)
print(f"Created {dst}. Fill idea.md before running intake. Keep this workspace private.")
