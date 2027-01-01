from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import unquote, urljoin, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener
from urllib.robotparser import RobotFileParser
from xml.etree import ElementTree
from xml.sax.saxutils import escape
import json
import re


ROOT = Path(__file__).resolve().parents[2]
ORIGIN = "https://graymatterdigitalsolutions.com"
NS = "http://www.sitemaps.org/schemas/sitemap/0.9"
IMAGE_NS = "http://www.google.com/schemas/sitemap-image/1.1"
PROBE = "/seo-release-page-does-not-exist"
# Set only when public page content, structured data, or links change materially.
LAST_MODIFIED = {
    "index.html": "2027-01-01",
    "services.html": "2027-01-01",
    "start-a-project.html": "2027-01-01",
    "pricing.html": "2027-01-01",
    "services/ai-consulting.html": "2027-01-01",
    "services/apps-and-ai.html": "2027-01-01",
    "services/backup-recovery.html": "2027-01-01",
    "services/business-opportunity-finder.html": "2027-01-01",
    "services/business-security.html": "2027-01-01",
    "services/business-technology-checkup.html": "2027-01-01",
    "services/business-websites.html": "2027-01-01",
    "services/pc-performance-protection.html": "2027-01-01",
    "services/process-documentation.html": "2027-01-01",
    "services/technology-cost-cleanup.html": "2027-01-01",
    "services/technology-partner.html": "2027-01-01",
    "services/work-from-anywhere.html": "2027-01-01",
    "services/workflow-automation.html": "2027-01-01",

    "articles/index.html": "2027-01-01",
    "articles/why-your-computer-freezes.html": "2027-01-01",
    "articles/ai-basics-guide.html": "2027-01-01",
    "articles/ai-for-small-business-where-to-start.html": "2027-01-01",
    "articles/ai-receptionist-for-small-business.html": "2027-01-01",
    "articles/ai-agent-ready-website-forms.html": "2027-01-01",
    "articles/claude-prompting-guide-for-business.html": "2027-01-01",
    "articles/chatgpt-prompts-for-small-business.html": "2027-01-01",
    "articles/codex-prompting-guide.html": "2027-01-01",
    "articles/grok-prompting-guide.html": "2027-01-01",
    "articles/business-automation-first-steps.html": "2027-01-01",
    "articles/small-business-website-or-app.html": "2027-01-01",
    "articles/aeo-for-small-business-websites.html": "2027-01-01",
    "articles/aeo-service-page-rewrite.html": "2027-01-01",
    "articles/how-to-use-ai-job-notes-to-estimate.html": "2027-01-01",
    "articles/how-to-use-ai-reply-to-google-reviews.html": "2027-01-01",
    "articles/ai-labs-becoming-companies.html": "2027-01-01",
    "articles/ai-slop-is-a-craft-problem.html": "2027-01-01",
    "articles/claude-users-wish-they-knew.html": "2027-01-01",
    "articles/laptop-models-catching-frontier-ai-labs.html": "2027-01-01",
    "articles/ai-future-of-jobs-operational-friction.html": "2027-01-01",
    "articles/future-of-private-ai-alabama.html": "2027-01-01",
    "articles/next-ai-console-wars.html": "2027-01-01",
    "articles/nvidia-apple-of-artificial-intelligence.html": "2027-01-01",
    "articles/20-ai-concepts-every-business-owner-should-know.html": "2027-01-01",
    "articles/your-next-customer-might-send-a-machine.html": "2027-01-01",
    "articles/you-vibe-coded-something.html": "2027-01-01",
    "articles/own-the-intelligence.html": "2027-01-01",
}


def page_route(source):
    return "/" + (source.removesuffix("index.html") if source.endswith("/index.html")
                  or source == "index.html" else source.removesuffix(".html"))


def noindex(value):
    return bool(re.search(r"\b(?:noindex|none)\b", value, re.I))


class Page(HTMLParser):
    def __init__(self, html):
        super().__init__(convert_charrefs=True)
        self.title = ""
        self.h1 = 0
        self.h1_text = ""
        self.canonicals = []
        self.meta = {}
        self.ids = set()
        self.links = set()
        self.structured = []
        self.article_depth = 0
        self.article_images = []
        self.capture = None
        self.feed(html)
        self.close()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "article":
            self.article_depth += 1
        if tag == "img" and self.article_depth:
            self.article_images.append(attrs)
        if attrs.get("id"):
            self.ids.add(attrs["id"])
        if tag == "h1":
            self.h1 += 1
        if tag == "a" and attrs.get("href"):
            self.links.add(attrs["href"])
        if tag == "link" and "canonical" in (attrs.get("rel") or "").split():
            self.canonicals.append(attrs.get("href"))
        if tag == "meta":
            key = (attrs.get("name") or attrs.get("property") or "").lower()
            self.meta.setdefault(key, []).append(attrs.get("content") or "")
        if tag in ("title", "h1") or (tag == "script" and attrs.get("type") == "application/ld+json"):
            self.capture = tag
            self.chunks = []

    def handle_data(self, data):
        if self.capture:
            self.chunks.append(data)

    def handle_endtag(self, tag):
        if tag == "article":
            self.article_depth = max(0, self.article_depth - 1)
        if tag == self.capture:
            value = "".join(self.chunks).strip()
            if tag == "title":
                self.title = value
            elif tag == "h1":
                self.h1_text = value
            else:
                self.structured.append(value)
            self.capture = None

    def index_blocked(self):
        return any(noindex(value) for key in ("robots", "googlebot")
                   for value in self.meta.get(key, []))


def article_image_urls(pages):
    """Discover the visible lead illustration from each article's static HTML."""
    return {
        source: urljoin(ORIGIN + page_route(source), page.article_images[0]["src"])
        for source, page in pages.items()
        if source.startswith("articles/") and source != "articles/index.html"
        and page.article_images and page.article_images[0].get("src")
    }


def render_sitemap(sources, article_images=None):
    article_images = article_images or {}
    image_namespace = f' xmlns:image="{IMAGE_NS}"' if article_images else ""
    entries = "".join(f"  <url><loc>{escape(ORIGIN + page_route(source))}</loc>"
                      + (f"<lastmod>{LAST_MODIFIED[source]}</lastmod>" if source in LAST_MODIFIED else "")
                      + (f"<image:image><image:loc>{escape(article_images[source])}</image:loc></image:image>"
                         if source in article_images else "")
                      + "</url>\n" for source in sources)
    return f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="{NS}"{image_namespace}>\n{entries}</urlset>\n'



def check_page(page, expected, policy):
    errors = []
    if not page.title or page.h1 != 1:
        errors.append("Expected a title and exactly one H1")
    if page.canonicals != [expected]:
        errors.append(f"Expected canonical {expected}, got {page.canonicals}")
    if page.index_blocked() != (policy == "noindex"):
        errors.append(f"Robots directives disagree with {policy} policy")
    if policy == "index":
        if len(page.meta.get("description", [])) != 1 or not page.meta["description"][0].strip():
            errors.append("Expected one nonempty meta description")
        if page.meta.get("og:url") != [expected]:
            errors.append(f"Expected og:url {expected}")
    for block in page.structured:
        try:
            data = json.loads(block)
            if isinstance(data, dict) and data.get("@type") == "BlogPosting":
                if data.get("headline") != page.h1_text:
                    errors.append("BlogPosting headline must match the visible H1")
                if page.meta.get("description") != [data.get("description")]:
                    errors.append("BlogPosting description must match the meta description")
                if data.get("mainEntityOfPage") != expected:
                    errors.append("BlogPosting mainEntityOfPage must match the canonical route")
                if not data.get("datePublished") or not data.get("dateModified") or data["dateModified"] < data["datePublished"]:
                    errors.append("BlogPosting dates must preserve publication and reflect later edits")
                if page.meta.get("article:modified_time") != [data.get("dateModified")]:
                    errors.append("Article modified time must match BlogPosting dateModified")
                if page.meta.get("twitter:description") != page.meta.get("description"):
                    errors.append("Twitter description must match the meta description")
        except json.JSONDecodeError as error:
            errors.append(f"Invalid JSON-LD: {error.msg}")
    return errors


def check_links(root, source, page, routes, pages):
    errors = []
    for raw in sorted(page.links):
        canonical_resolved = urljoin(ORIGIN + page_route(source), raw)
        variants = {urljoin(ORIGIN + "/" + source, raw), canonical_resolved}
        for resolved in sorted(variants):
            url = urlsplit(resolved)
            if url.netloc != urlsplit(ORIGIN).netloc or url.scheme not in ("http", "https"):
                continue
            path = unquote(url.path)
            target = routes.get(path, path.lstrip("/"))
            if resolved == canonical_resolved and target in pages and path != page_route(target):
                errors.append(f"Noncanonical internal link {raw} -> {page_route(target)}")
            candidate = root / target
            if candidate.is_dir():
                candidate /= "index.html"
            if not candidate.is_file():
                errors.append(f"Broken link {raw} -> {path}")
            elif url.fragment and target in pages and unquote(url.fragment) not in pages[target].ids:
                errors.append(f"Missing fragment {url.fragment} in {target}")
    return sorted(set(errors))


def check_robots(content, indexed):
    parser = RobotFileParser()
    parser.parse(content.splitlines())
    errors = []
    if ORIGIN + "/sitemap.xml" not in (parser.site_maps() or []):
        errors.append("robots.txt does not advertise the canonical sitemap")
    for source in indexed:
        url = ORIGIN + page_route(source)
        for agent in ("Googlebot", "bingbot", "OAI-SearchBot"):
            if not parser.can_fetch(agent, url):
                errors.append(f"robots.txt blocks {agent} from {url}")
    return errors


def check_article_assets(root, source, page):
    if not source.startswith("articles/") or source == "articles/index.html":
        return []
    errors = []
    expected = ORIGIN + page_route(source)
    if not page.article_images:
        errors.append("Article must have a visible, crawlable lead image")
    for image in page.article_images:
        reference = image.get("src", "")
        resolved = urlsplit(urljoin(expected, reference))
        if not reference or resolved.netloc != urlsplit(ORIGIN).netloc or not (root / unquote(resolved.path.lstrip("/"))).is_file():
            errors.append(f"Article image missing or not hosted on the site: {reference}")
        if not (image.get("alt") or "").strip():
            errors.append(f"Article image needs descriptive alt text: {reference}")
    social = page.meta.get("og:image", [])
    if len(social) != 1 or social != page.meta.get("twitter:image"):
        errors.append("Article social previews must use one matching image")
    else:
        resolved = urlsplit(social[0])
        image_path = root / unquote(resolved.path.lstrip("/"))
        if resolved.scheme != "https" or resolved.netloc != urlsplit(ORIGIN).netloc or not image_path.is_file():
            errors.append("Article social preview must resolve to a local HTTPS image")
        else:
            with image_path.open("rb") as image_file:
                header = image_file.read(12)
            image_kind = ("image/jpeg" if header.startswith(b"\xff\xd8") else
                          "image/png" if header.startswith(b"\x89PNG\r\n\x1a\n") else
                          "image/webp" if header.startswith(b"RIFF") and header[8:12] == b"WEBP" else "")
            if not image_kind or page.meta.get("og:image:type") != [image_kind]:
                errors.append("Article social preview must be valid JPEG, PNG, or WebP and declare its MIME type")
    if not page.meta.get("og:image:alt", [""])[0].strip() or page.meta.get("og:image:alt") != page.meta.get("twitter:image:alt"):
        errors.append("Article social image needs matching descriptive alt text")
    for key in ("og:image:width", "og:image:height"):
        if not re.fullmatch(r"[1-9][0-9]*", page.meta.get(key, [""])[0]):
            errors.append(f"Article social image needs {key}")
    for block in page.structured:
        try:
            obj = json.loads(block)
        except json.JSONDecodeError:
            continue
        if isinstance(obj, dict) and obj.get("@type") == "BlogPosting" and [obj.get("image")] != social:
            errors.append("BlogPosting image must match the social preview")
    return errors


def check_source(root, manifest):
    errors = []
    policies = {source: policy for policy, group in manifest.items() for source in group}
    if len(policies) != sum(map(len, manifest.values())):
        errors.append("A page appears in more than one manifest entry")
    actual = {p.relative_to(root).as_posix() for pattern in
              ("*.html", "services/**/*.html", "industries/**/*.html", "publisher/**/*.html",
               "articles/**/*.html")
              for p in root.glob(pattern)}
    for source in sorted(actual ^ policies.keys()):
        errors.append(f"Public HTML manifest mismatch: {source}")
    pages = {source: Page((root / source).read_text(encoding="utf-8")) for source in sorted(actual)}
    routes = {page_route(source): source for source in pages}
    for source, policy in policies.items():
        if source not in pages:
            continue
        page = pages[source]
        expected = ORIGIN + page_route(source)
        for error in check_page(page, expected, policy) + check_links(root, source, page, routes, pages) + check_article_assets(root, source, page):
            errors.append(f"{source}: {error}")
    errors.extend(check_robots((root / "robots.txt").read_text(encoding="utf-8"),
                               manifest["index"] + manifest["noindex"]))
    expected = render_sitemap(manifest["index"], article_image_urls(pages))
    if (root / "sitemap.xml").read_text(encoding="utf-8") != expected:
        errors.append("sitemap.xml differs from the manifest; run the validator with --write-sitemap")
    return errors


class Trace(HTTPRedirectHandler):
    def __init__(self):
        self.hops = []

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        self.hops.append((req.full_url, code, newurl))
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def fetch(url):
    trace = Trace()
    opener = build_opener(trace)
    request = Request(url, headers={"User-Agent": "GrayMatterSiteCheck/1.0", "Cache-Control": "no-cache"})
    try:
        response = opener.open(request, timeout=12)
    except HTTPError as error:
        response = error
    with response:
        return response.status, response.geturl(), response.headers, response.read().decode("utf-8", "replace"), trace.hops


def check_deployed(manifest):
    errors = []
    for path in ("/robots.txt", "/sitemap.xml"):
        status, final, _, body, hops = fetch(ORIGIN + path)
        print(f"{path}: {hops} -> {status} {final}")
        if status != 200 or hops:
            errors.append(f"{path} must return 200 directly")
        elif path == "/robots.txt":
            errors.extend(check_robots(body, manifest["index"] + manifest["noindex"]))
        else:
            urls = [entry.text for entry in ElementTree.fromstring(body).findall(f"{{{NS}}}url/{{{NS}}}loc")]
            expected = [ORIGIN + page_route(source) for source in manifest["index"]]
            if sorted(urls) != sorted(expected):
                errors.append("Deployed sitemap URLs differ from the manifest")

    def inspect(item):
        source, policy = item
        url = ORIGIN + page_route(source)
        status, final, headers, body, hops = fetch(url)
        failures = check_page(Page(body), url, policy)
        if status != 200 or final != url or hops:
            failures.append(f"Expected direct 200, got {hops} -> {status} {final}")
        if policy != "noindex" and any(noindex(value) for value in headers.get_all("X-Robots-Tag", [])):
            failures.append("Unexpected X-Robots-Tag blocks indexing")
        return [f"{url}: {failure}" for failure in failures]

    with ThreadPoolExecutor(max_workers=6) as pool:
        items = [(source, policy) for policy, group in manifest.items() for source in group]
        for failures in pool.map(inspect, items):
            errors.extend(failures)

    for old in ("/index.html", "/services/business-websites.html", "/industries/detailers.html",
                "/services/business-websites/", PROBE, "http://graymatterdigitalsolutions.com/",
                "https://www.graymatterdigitalsolutions.com/"):
        url = old if old.startswith("http") else ORIGIN + old + "?site-check=1"
        status, final, _, _, hops = fetch(url)
        print(f"{url}: {hops} -> {status} {final}")
        if old == PROBE and status != 404:
            errors.append(f"Missing path should return 404, got {status}")
        if old in ("/index.html", "/services/business-websites.html", "/industries/detailers.html",
                   "/services/business-websites/"):
            expected = ORIGIN + ("/" if old == "/index.html" else old.removesuffix(".html").rstrip("/"))
            if status != 200 or final != expected + "?site-check=1":
                errors.append(f"Legacy route lost its destination or query: {url}")
    return errors


def main():
    parser = ArgumentParser(description="Generate and validate the public Gray Matter sitemap")
    parser.add_argument("--write-sitemap", action="store_true")
    parser.add_argument("--deployed", action="store_true", help="Also check the production site")
    args = parser.parse_args()
    manifest = json.loads((Path(__file__).with_name("pages.json")).read_text(encoding="utf-8"))
    if args.write_sitemap:
        articles = {source: Page((ROOT / source).read_text(encoding="utf-8"))
                    for source in manifest["index"] if source.startswith("articles/")}
        (ROOT / "sitemap.xml").write_text(render_sitemap(manifest["index"], article_image_urls(articles)), encoding="utf-8", newline="\n")
    errors = check_source(ROOT, manifest)
    if args.deployed:
        try:
            errors.extend(check_deployed(manifest))
        except (URLError, TimeoutError, ElementTree.ParseError) as error:
            errors.append(f"Production check could not complete: {error}")
    for error in errors:
        print(f"ERROR: {error}")
    if not errors:
        print(f"Validated {sum(map(len, manifest.values()))} public pages and {len(manifest['index'])} sitemap URLs.")
    return bool(errors)


if __name__ == "__main__":
    raise SystemExit(main())
