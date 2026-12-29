"""Derive record status from real stage verdicts; never invent completion."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
shelf = root / "concepts"
if not shelf.exists():
    print("No private concept records. Run new_concept.py.")
else:
    for record in sorted(x for x in shelf.iterdir() if x.is_dir()):
        stages = sorted(record.glob("[0-9][0-9]_*"))
        if len(stages) != 5:
            print(f"{record.name}: invalid stage structure")
            continue
        state = "preview verified (not launched)"
        for stage in stages:
            check = stage / "output" / "check.md"
            if not check.is_file():
                state = f"{stage.name}: waiting for check"
                break
            lines = check.read_text(encoding="utf-8").splitlines()
            verdict = lines[0].strip() if lines else ""
            if verdict != "pass":
                state = f"{stage.name}: {verdict if verdict.startswith('fail:') else 'invalid or missing verdict'}"
                break
        print(f"{record.name}: {state}")
