#!/usr/bin/env python3
"""Gray Matter marketing content engine. Standard library only.

  python3 ops/tools/content.py validate
  python3 ops/tools/content.py index
  python3 ops/tools/content.py search <words...> [--pillar X] [--service X] [--status X]
  python3 ops/tools/content.py export-muse --start 2026-11-23 --days 14 [--include-drafts]
  python3 ops/tools/content.py approve <id> [<id> ...]
  python3 ops/tools/content.py mark-posted <id> --date 2026-11-23 --url https://...
  python3 ops/tools/content.py reel-spec <id>      # campaign data for a Reel (ops/marketing/video/engine)
"""
import argparse
import csv
import datetime as dt
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MKT = ROOT / "ops" / "marketing"
POSTS, RESEARCH, MUSE, INDEX = MKT / "posts", MKT / "research", MKT / "muse", MKT / "index"
POSTED_LOG = MKT / "posted-log.csv"

POST_FIELDS = ["id", "status", "platform", "pillar", "topic", "service", "industry", "keyword",
               "format", "hook", "cta", "image", "hashtags", "created"]
BRIEF_FIELDS = ["id", "title", "pillar", "services", "audience", "researched"]
BRIEF_SECTIONS = ["## The problem in the owner's words", "## What is actually going on",
                  "## Post angles", "## What Gray Matter does about it", "## Sources"]
BANNED = ["in today's digital", "game-changer", "game changer", "unlock", "leverage",
          "seamless", "cutting-edge", "cutting edge", "revolutioniz", "next level",
          "digital landscape", "are you tired of", "look no further", "it's no secret",
          "elevate", "supercharge", "robust", "empower", "fast-paced", "in this day and age"]
BODY_WORDS = (45, 130)
HOOK_MAX = 125  # observed mobile Feed fold before "See more"; see CAPTION_RULES.md
# Meta demotes engagement bait: explicit asks for likes, shares, comments, tags or votes (CAPTION_RULES.md R2).
BAIT = re.compile(r"\b(like (this|if)|share (this|if|with)|tag (a|someone|your|a friend)|comment (yes|below|if|\")"
                  r"|type (yes|1|\")|drop a|smash|follow (us )?for|vote|tell us in the comments|let us know below)\b", re.I)
CLICKBAIT = ["you won't believe", "this one trick", "the secret", "what happened next", "shocking",
             "nobody tells you", "will blow your mind"]
DUP_BODY, DUP_HOOK = 0.30, 0.60
EMOJI = re.compile("[\U0001F300-\U0001FAFF☀-➿]")


def rel(path):
    """Repository-relative path when inside the repo, else the absolute path."""
    try:
        return str(Path(path).resolve().relative_to(ROOT))
    except ValueError:
        return str(path)


def load_json(name):
    return json.loads((MKT / "data" / name).read_text(encoding="utf-8"))


def service_slugs():
    js = (ROOT / "js" / "data.js").read_text(encoding="utf-8")
    services = set(re.findall(r"url: 'services/([a-z0-9-]+)(?:\.html)?'", js))
    industries = set(re.findall(r"url: 'industries/([a-z0-9-]+)(?:\.html)?'", js))
    return services, industries


def parse(path):
    """Return (front matter dict, body) for a Markdown file with flat front matter."""
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        return {}, text
    head, _, body = text[4:].partition("\n---\n")
    meta = {}
    for line in head.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        key, sep, value = line.partition(":")
        if sep:
            meta[key.strip()] = re.sub(r"\s+#\s.*$", "", value).strip()
    return meta, body.strip()


def words(text):
    return re.findall(r"[a-z0-9']+", text.lower())


def shingles(text, n=3):
    w = words(text)
    return {" ".join(w[i:i + n]) for i in range(max(len(w) - n + 1, 1))}


def jaccard(a, b):
    return len(a & b) / len(a | b) if a and b else 0.0


def load_posts():
    return [(p, *parse(p)) for p in sorted(POSTS.glob("*.md"))]


def load_briefs():
    return [(p, *parse(p)) for p in sorted(RESEARCH.glob("*.md"))]


def posted_ids():
    if not POSTED_LOG.exists():
        return set()
    with POSTED_LOG.open(encoding="utf-8") as f:
        return {row["id"] for row in csv.DictReader(f)}


def check_post(path, meta, body, cfg, ctas, services, industries):
    errs = []
    for field in POST_FIELDS:
        if not meta.get(field):
            errs.append(f"missing field '{field}'")
    if errs:
        return errs
    if meta["id"] != path.stem:
        errs.append("id does not match filename")
    if meta["status"] not in cfg["statuses"]:
        errs.append(f"status '{meta['status']}' not allowed")
    if meta["platform"] != "facebook":
        errs.append("platform must be facebook")
    if meta["pillar"] not in cfg["pillars"]:
        errs.append(f"unknown pillar '{meta['pillar']}'")
    topic = cfg["topics"].get(meta["topic"])
    if not topic:
        errs.append(f"unknown topic '{meta['topic']}'")
    elif topic["pillar"] != meta["pillar"]:
        errs.append(f"pillar should be '{topic['pillar']}' for topic {meta['topic']}")
    if meta["service"] not in services:
        errs.append(f"unknown service '{meta['service']}'")
    if meta["industry"] != "any" and meta["industry"] not in industries:
        errs.append(f"unknown industry '{meta['industry']}'")
    if meta["format"] not in cfg["formats"]:
        errs.append(f"unknown format '{meta['format']}'")
    if meta["cta"] not in ctas["ctas"]:
        errs.append(f"unknown cta '{meta['cta']}'")
    if len(meta["hook"]) > HOOK_MAX:
        errs.append(f"hook is {len(meta['hook'])} characters; keep it within {HOOK_MAX} so it shows before 'See more'")
    question = meta.get("question", "")
    if question and (not question.endswith("?") or len(question) > 140):
        errs.append("question must end with '?' and be 140 characters or fewer")
    kw = [w for w in words(meta["keyword"]) if len(w) > 3]
    missing = [w for w in kw if w not in words(body + " " + question)]
    if not kw or missing:
        errs.append(f"keyword words missing from the caption: {', '.join(missing) or meta['keyword']}")
    if not (ROOT / meta["image"]).is_file():
        errs.append(f"image not found: {meta['image']}")
    tags = meta["hashtags"].split()
    if not 1 <= len(tags) <= 4 or any(not t.startswith("#") for t in tags):
        errs.append("hashtags: 1 to 4, each starting with #")
    try:
        dt.date.fromisoformat(meta["created"])
    except ValueError:
        errs.append("created must be YYYY-MM-DD")
    first = body.splitlines()[0].strip() if body else ""
    if first != meta["hook"]:
        errs.append("first body line must equal hook")
    count = len(words(body))
    if not BODY_WORDS[0] <= count <= BODY_WORDS[1]:
        errs.append(f"body is {count} words, needs {BODY_WORDS[0]} to {BODY_WORDS[1]}")
    low = (body + " " + question).lower()
    if BAIT.search(low):
        errs.append(f"engagement bait: '{BAIT.search(low).group(0)}' (Meta demotes it)")
    for phrase in CLICKBAIT:
        if phrase in low:
            errs.append(f"clickbait phrase '{phrase}'")
    for phrase in BANNED:
        if phrase in low:
            errs.append(f"banned phrase '{phrase}'")
    if "%" in body:
        errs.append("no percentages in a post body")
    for price in re.findall(r"\$[\d,]+", body):
        if price not in ctas["approved_prices"]:
            errs.append(f"price {price} is not an approved public price")
    if "#" in body or "http" in low:
        errs.append("no hashtags or links in the body; the exporter appends them")
    if len(EMOJI.findall(body)) > 2:
        errs.append("more than 2 emoji")
    return errs


def check_brief(path, meta, body, cfg):
    errs = [f"missing field '{f}'" for f in BRIEF_FIELDS if not meta.get(f)]
    if errs:
        return errs
    if meta["id"] not in cfg["topics"]:
        errs.append(f"unknown topic id '{meta['id']}'")
    if not path.name.startswith(meta["id"] + "-"):
        errs.append("filename must start with '<id>-'")
    for section in BRIEF_SECTIONS:
        if section not in body:
            errs.append(f"missing section '{section}'")
    sources = body.split("## Sources")[-1] if "## Sources" in body else ""
    urls = set(re.findall(r"https://[^\s)>\]]+", sources))
    if len(urls) < 2:
        errs.append("needs at least 2 https sources")
    facts = body.split("## What is actually going on")[-1].split("## Post angles")[0]
    if not re.search(r"\[\d+\]", facts):
        errs.append("facts section has no [n] source markers")
    angles = body.split("## Post angles")[-1].split("## What Gray Matter")[0]
    if len(re.findall(r"^\s*[-*\d]", angles, re.M)) < 5:
        errs.append("needs at least 5 post angles")
    return errs


def validate(quiet=False):
    cfg, ctas = load_json("pillars.json"), load_json("ctas.json")
    services, industries = service_slugs()
    problems = []
    posts = load_posts()
    for path, meta, body in posts:
        for err in check_post(path, meta, body, cfg, ctas, services, industries):
            problems.append(f"{rel(path)}: {err}")
    seen_hooks = {}
    sh = [(p, m, shingles(b), shingles(m.get("hook", ""), 2)) for p, m, b in posts]
    for i, (p, m, body_sh, hook_sh) in enumerate(sh):
        hook = m.get("hook", "").lower()
        if hook in seen_hooks:
            problems.append(f"{p.name}: hook duplicates {seen_hooks[hook]}")
        seen_hooks[hook] = p.name
        for q, _, other_body, other_hook in sh[:i]:
            if jaccard(body_sh, other_body) > DUP_BODY:
                problems.append(f"{p.name}: body is a near-duplicate of {q.name}")
            elif jaccard(hook_sh, other_hook) > DUP_HOOK:
                problems.append(f"{p.name}: hook is a near-duplicate of {q.name}")
    openers = {}
    for p, m, _ in posts:
        openers.setdefault(" ".join(words(m.get("hook", ""))[:3]), []).append(p.name)
    for opener, names in openers.items():
        if opener and len(names) > 2:
            problems.append(f"{len(names)} hooks open with '{opener}': {', '.join(names)}")
    briefs = load_briefs()
    for path, meta, body in briefs:
        for err in check_brief(path, meta, body, cfg):
            problems.append(f"{rel(path)}: {err}")
    if not quiet:
        for line in problems:
            print("FAIL", line)
        print(f"{len(posts)} posts, {len(briefs)} briefs, {len(problems)} problems")
    return problems


def build_index():
    posts, briefs, done = load_posts(), load_briefs(), posted_ids()
    INDEX.mkdir(exist_ok=True)
    rows = []
    for path, meta, body in posts:
        status = "posted" if meta["id"] in done else meta["status"]
        rows.append({**{k: meta.get(k, "") for k in POST_FIELDS}, "status": status,
                     "words": len(words(body)), "path": str(rel(path)),
                     "body": body})
    data = {"generated": dt.date.today().isoformat(), "posts": rows,
            "briefs": [{"id": m.get("id"), "title": m.get("title"), "pillar": m.get("pillar"),
                        "services": m.get("services"), "path": str(rel(p))}
                       for p, m, _ in briefs]}
    (INDEX / "content-index.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    out = ["# Content index", "", f"Generated {data['generated']} by `ops/tools/content.py index`.",
           "", "## Posts", "", "| ID | Status | Pillar | Topic | Service | Format | Hook |",
           "|---|---|---|---|---|---|---|"]
    for r in rows:
        out.append(f"| [{r['id']}](../posts/{r['id']}.md) | {r['status']} | {r['pillar']} | "
                   f"{r['topic']} | {r['service']} | {r['format']} | {r['hook']} |")
    out += ["", "## Research briefs", "", "| ID | Title | Pillar | Services |", "|---|---|---|---|"]
    for b in data["briefs"]:
        name = Path(b["path"]).name
        out.append(f"| [{b['id']}](../research/{name}) | {b['title']} | {b['pillar']} | {b['services']} |")
    (INDEX / "content-index.md").write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"indexed {len(rows)} posts and {len(briefs)} briefs")
    return data


def search(args):
    terms = [t.lower() for t in args.words]
    hits = 0
    for path, meta, body in load_posts() + load_briefs():
        hay = (json.dumps(meta) + " " + body).lower()
        if not all(t in hay for t in terms):
            continue
        if args.pillar and meta.get("pillar") != args.pillar:
            continue
        if args.service and args.service not in (meta.get("service", "") + meta.get("services", "")):
            continue
        if args.status and meta.get("status") != args.status:
            continue
        hits += 1
        print(f"{rel(path)}  [{meta.get('pillar')}]  {meta.get('hook') or meta.get('title')}")
    print(f"{hits} match(es)")


def caption(meta, body, ctas):
    """Facebook and Instagram text for one post. Order: body, question, CTA, hashtags."""
    cta = ctas["ctas"][meta["cta"]]
    cta = cta.replace("{service_url}", f"{ctas['site']}/services/{meta['service']}")
    question = meta.get("question", "")
    ig_cta = ctas["instagram_ctas"].get(meta["cta"], ctas["instagram_ctas"]["_default"])
    tags = meta["hashtags"].split()
    ig_tags = list(dict.fromkeys(tags + ctas["base_hashtags"]))[:5]
    parts = [body] + ([question] if question else [])
    fb = "\n\n".join(parts + [cta, " ".join(tags)])
    ig = "\n\n".join(parts + [ig_cta, " ".join(ig_tags)])
    return {"body": body, "question": question, "cta": cta, "hashtags": " ".join(tags),
            "ig_cta": ig_cta, "ig_hashtags": " ".join(ig_tags), "facebook": fb, "instagram": ig}


def pick_queue(posts, done, days, include_drafts):
    """Round-robin across pillars so consecutive days never repeat a pillar or topic."""
    ok = {"approved", "queued"} | ({"draft"} if include_drafts else set())
    pool = [(m, b) for _, m, b in posts if m["status"] in ok and m["id"] not in done]
    by_pillar = {}
    for item in pool:
        by_pillar.setdefault(item[0]["pillar"], []).append(item)
    lead = ["grow", "save-time", "protect", "get-it-handled", "save-money"]  # GTM: lead with getting customers
    order = sorted(by_pillar, key=lambda k: (lead.index(k) if k in lead else len(lead), k))
    queue, used_topics = [], []
    focus = set(load_json("pillars.json").get("focus_industries", []))
    i = 0
    while len(queue) < days and any(by_pillar.values()):
        bucket = by_pillar[order[i % len(order)]]
        i += 1
        if not bucket:
            continue
        recent = used_topics[-3:]
        choice = min(bucket, key=lambda x: (used_topics.count(x[0]["topic"]), x[0]["topic"] in recent,
                                             x[0]["industry"] not in focus))
        bucket.remove(choice)
        queue.append(choice)
        used_topics.append(choice[0]["topic"])
    return queue


def export_muse(args):
    problems = validate(quiet=True)
    if problems:
        sys.exit(f"refusing to export: {len(problems)} validation problem(s). Run validate.")
    ctas, posts = load_json("ctas.json"), load_posts()
    queue = pick_queue(posts, posted_ids(), args.days, args.include_drafts)
    if not queue:
        sys.exit("nothing to export: no approved, unposted posts (use --include-drafts for a review queue)")
    start = dt.date.fromisoformat(args.start)
    unapproved = sum(1 for m, _ in queue if m["status"] == "draft")
    state = ("APPROVAL QUEUE. Contains drafts the owner has not approved. Do not publish."
             if unapproved else "Approved by the owner in GitHub. Confirm schedule before publishing.")
    items, caps = [], [
        "# GRAY MATTER — FACEBOOK & INSTAGRAM DAILY CAPTIONS", "",
        f"**Status:** {state}  ",
        "**Source of truth:** GitHub `ops/marketing/posts/` (this file is generated; do not edit it here).  ",
        f"**Sequence:** Day 1 through Day {len(queue)}, one post per day starting {start:%a %b %d, %Y}. "
        "Dates are suggestions, not a scheduled automation.", "",
        "## Platform rules", "",
        "- **Facebook:** post the **Facebook text** exactly as written. The link in it is meant to be clickable.",
        "- **Instagram (feed):** post the **Instagram text**. Use it only after confirming the Instagram bio link "
        "opens https://graymatterdigitalsolutions.com; if it does not, skip Instagram for that day and report it.",
        "- Use the text exactly as written. Do not add statistics, prices, claims, emoji, or requests to like, "
        "share, tag or comment (Meta reduces distribution of engagement bait).", ""]
    for n, (meta, body) in enumerate(queue, 1):
        day = start + dt.timedelta(days=n - 1)
        c = caption(meta, body, ctas)
        image = Path(meta["image"]).name
        items.append({"day": n, "date": day.isoformat(), "id": meta["id"], "status": meta["status"],
                      "platforms": ["facebook", "instagram"], "pillar": meta["pillar"], "topic": meta["topic"],
                      "keyword": meta["keyword"], "image": image, "image_repo_path": meta["image"],
                      "caption": c["body"], "question": c["question"], "cta": c["cta"],
                      "hashtags": c["hashtags"], "full_text": c["facebook"],
                      "instagram_text": c["instagram"]})
        caps += ["---", "", f"## Day {n} — {meta['hook']}", "",
                 f"**Post ID:** `{meta['id']}`  ", f"**Image:** `{image}`  ",
                 f"**Suggested date:** {day:%a %b %d, %Y}  ",
                 f"**Approval:** {'approved' if meta['status'] != 'draft' else 'NOT YET APPROVED'}", "",
                 "### Facebook text", "", "```", c["facebook"], "```", "",
                 "### Instagram text", "", "```", c["instagram"], "```", ""]
    images = sorted({i["image"] for i in items})
    flow = [
        "# GRAY MATTER — MUSE SOCIAL POSTING WORKFLOW", "",
        f"**Status:** {state}  ",
        "**Owner:** Gray Matter LLC. **Channels:** the Gray Matter Facebook page and Instagram profile.  ",
        "**Captions:** `README_DAILY_CAPTIONS.md` in this folder. **Machine-readable copy:** `queue.json`.", "",
        "## Purpose", "",
        f"Post {len(queue)} posts, one per day, in Day order, to Facebook and Instagram. Each post pairs one caption with one "
        "approved Gray Matter image from this folder. The goal is inquiries from small-business owners "
        "through the Gray Matter website.", "",
        "## Required setup", "",
        "1. Confirm Muse is connected to the Gray Matter Facebook page and Instagram profile, not a personal profile.",
        "1a. Confirm the Instagram bio link opens https://graymatterdigitalsolutions.com before using any Instagram text.",
        "2. Confirm every image listed below is present in this folder.",
        "3. Confirm the start date, daily time and time zone (America/Chicago) with the owner.",
        "4. Show the owner a preview of every post (image, caption, date) and get approval before "
        "unattended publishing. Any entry marked NOT YET APPROVED must be approved individually.", "",
        "## Images used", ""] + [f"- `{name}`" for name in images] + ["",
        "## Daily workflow", "",
        "1. Check the Facebook page for that day's Post ID or caption. Never double-post.",
        "2. Use the matching image unchanged: no cropping, filters, AI edits or new logos.",
        "3. Publish the platform's text block exactly as written (Facebook text on Facebook, Instagram text on Instagram).",
        "3a. Best window: 11:00-13:00 or 18:00-20:00 America/Chicago, when owners check their phones. Keep the same time each day.",
        "3b. Reply to every comment within the same day, in a full sentence. Conversations are a ranking signal.",
        "4. Record Post ID, date and time, post URL and outcome. Report failures; do not blindly retry.",
        "5. Send the record back so `ops/marketing/posted-log.csv` can be updated in GitHub. "
        "Posts in that log are never queued again.", "",
        "## Safeguards", "",
        "- Do not invent statistics, prices, client names, testimonials or results.",
        "- Prices may only appear as written in the caption.",
        "- Do not edit, rename or delete files in this folder. It is regenerated from GitHub.",
        "- If a link fails to open, pause that post and report it.", "",
        "## Definition of done", "",
        f"- {len(queue)} posts published in order, one per day, each with its matching image.",
        "- No duplicates. A post URL recorded for every Post ID.", ""]
    MUSE.mkdir(exist_ok=True)
    (MUSE / "README_MUSE_WORKFLOW.md").write_text("\n".join(flow), encoding="utf-8")
    (MUSE / "README_DAILY_CAPTIONS.md").write_text("\n".join(caps), encoding="utf-8")
    (MUSE / "queue.json").write_text(json.dumps(
        {"generated": dt.date.today().isoformat(), "start": start.isoformat(),
         "approved": unapproved == 0, "images": images, "posts": items}, indent=2) + "\n",
        encoding="utf-8")
    print(f"exported {len(queue)} posts ({unapproved} unapproved) to {rel(MUSE)}")


def set_status(ids, status):
    for post_id in ids:
        path = POSTS / f"{post_id}.md"
        if not path.exists():
            sys.exit(f"no such post: {post_id}")
        text = path.read_text(encoding="utf-8")
        path.write_text(re.sub(r"^status:.*$", f"status: {status}", text, count=1, flags=re.M),
                        encoding="utf-8")
        print(f"{post_id} -> {status}")


REEL_ACCENT = {"grow": "#B8E1D0", "save-time": "#B8E1D0", "save-money": "#F3C969",
               "protect": "#E9785D", "get-it-handled": "#F3C969"}
REEL_LOGO = "assets/gray-matter-media-package/brand/approved-reference/gm-logo-horizontal-approved.png"


def _unescape_js(text):
    text = re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m.group(1), 16)), text)
    return text.replace("\\'", "'")


def service_copy():
    """slug -> {name, outcome}: the approved service wording in js/data.js."""
    js = (ROOT / "js" / "data.js").read_text(encoding="utf-8")
    pat = (r"slug: '([a-z0-9-]+)',\s*name: '((?:[^'\\]|\\.)*)',\s*short: '(?:[^'\\]|\\.)*',"
           r".*?outcome: '((?:[^'\\]|\\.)*)'")
    return {m.group(1): {"name": _unescape_js(m.group(2)), "outcome": _unescape_js(m.group(3))}
            for m in re.finditer(pat, js, re.S)}


def _scene_len(text, lo, hi):
    n = len(text.split())
    return round(min(hi, max(lo, 0.9 + n * 0.12 + max(1.8, n / 3.0))), 2)


def reel_spec(post_id):
    """Campaign data for one Reel: the post's hook, the approved service outcome, the CTA.
    Only a post that passes validation can become a Reel. No text is written here."""
    path = POSTS / f"{post_id}.md"
    if not path.exists():
        sys.exit(f"no such post: {post_id}")
    bad = [p for p in validate(quiet=True) if post_id in p]
    if bad:
        sys.exit("refusing: the post does not validate:\n" + "\n".join(bad))
    meta, _ = parse(path)
    svc = service_copy().get(meta["service"])
    if not svc:
        sys.exit(f"no approved wording for service {meta['service']} in js/data.js")
    contact = json.loads((MKT / "ads" / "ads.json").read_text(encoding="utf-8"))["contact"]
    d_hook = _scene_len(meta["hook"], 4.0, 8.0)
    d_ans = _scene_len(svc["outcome"], 3.6, 5.5)
    d_cta = 3.6
    return {
        "id": post_id, "keyword": meta["keyword"], "fps": 30,
        "duration": round(d_hook + d_ans + d_cta, 2),
        "brand": {"ink": "#152238", "paper": "#F7F4ED", "blue": "#2F64D6", "mint": "#B8E1D0",
                  "accent": REEL_ACCENT[meta["pillar"]]},
        "logo": REEL_LOGO,
        "formats": {"9x16": [1080, 1920], "1x1": [1080, 1080]},
        "scenes": [
            {"id": "hook", "type": "words", "start": 0, "end": d_hook, "text": meta["hook"], "stagger": 0.12},
            {"id": "answer", "type": "line", "start": d_hook, "end": round(d_hook + d_ans, 2),
             "kicker": svc["name"].upper(), "text": svc["outcome"]},
            {"id": "cta", "type": "cta", "start": round(d_hook + d_ans, 2), "end": round(d_hook + d_ans + d_cta, 2),
             "title": "Free 10-minute check", "sub": f"Text or call {contact['phone']}", "site": contact["site"]},
        ],
        "source": {"post": post_id, "service": meta["service"], "outcome_from": "js/data.js",
                   "contact_from": "ops/marketing/ads/ads.json"},
    }


def mark_posted(args):
    new = not POSTED_LOG.exists()
    if args.id in posted_ids():
        sys.exit(f"{args.id} is already in the posted log")
    with POSTED_LOG.open("a", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        if new:
            writer.writerow(["id", "platform", "date", "url"])
        writer.writerow([args.id, "facebook", args.date, args.url])
    set_status([args.id], "posted")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("validate")
    sub.add_parser("index")
    s = sub.add_parser("search")
    s.add_argument("words", nargs="*")
    s.add_argument("--pillar")
    s.add_argument("--service")
    s.add_argument("--status")
    e = sub.add_parser("export-muse")
    e.add_argument("--start", required=True)
    e.add_argument("--days", type=int, default=14)
    e.add_argument("--include-drafts", action="store_true")
    a = sub.add_parser("approve")
    a.add_argument("ids", nargs="+")
    m = sub.add_parser("mark-posted")
    m.add_argument("id")
    m.add_argument("--date", required=True)
    m.add_argument("--url", required=True)
    r = sub.add_parser("reel-spec")
    r.add_argument("id")
    args = ap.parse_args()
    if args.cmd == "validate":
        sys.exit(1 if validate() else 0)
    elif args.cmd == "index":
        build_index()
    elif args.cmd == "search":
        search(args)
    elif args.cmd == "export-muse":
        export_muse(args)
    elif args.cmd == "approve":
        set_status(args.ids, "approved")
    elif args.cmd == "mark-posted":
        mark_posted(args)
    elif args.cmd == "reel-spec":
        print(json.dumps(reel_spec(args.id), indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
