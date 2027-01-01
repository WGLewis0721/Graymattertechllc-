import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from check import Page, article_image_urls, check_article_assets, check_links, check_page, page_route, render_sitemap


class SiteSeoTest(unittest.TestCase):
    def test_valid_page_and_sitemap(self):
        expected = "https://graymatterdigitalsolutions.com/services"
        page = Page(f'<title>Services</title><h1>Services</h1>'
                    f'<link rel="canonical" href="{expected}">'
                    f'<meta name="description" content="Explore our services">'
                    f'<meta property="og:url" content="{expected}">')
        self.assertEqual(check_page(page, expected, "index"), [])
        self.assertIn(f"<loc>{expected}</loc>", render_sitemap(["services.html"]))
        self.assertEqual(page_route("publisher/index.html"), "/publisher/")

    def test_material_update_dates(self):
        with patch("check.LAST_MODIFIED", {"index.html": "2026-12-30", "services.html": "2026-12-31", "start-a-project.html": "2027-01-01"}):
            xml = render_sitemap(["index.html", "services.html", "start-a-project.html", "about.html"])
        self.assertEqual(xml.count("<lastmod>"), 3)
        self.assertIn("<loc>https://graymatterdigitalsolutions.com/start-a-project</loc><lastmod>2027-01-01</lastmod>", xml)
        self.assertIn("<loc>https://graymatterdigitalsolutions.com/about</loc></url>", xml)

    def test_article_metadata_matches_visible_content(self):
        url = "https://graymatterdigitalsolutions.com/articles/example"
        page = Page(f'<title>Example search title</title><h1>Example article</h1>'
                    f'<link rel="canonical" href="{url}">'
                    '<meta name="description" content="A useful example">'
                    f'<meta property="og:url" content="{url}">'
                    '<meta name="twitter:description" content="A useful example">'
                    '<meta property="article:modified_time" content="2027-01-01">'
                    '<script type="application/ld+json">{"@type":"BlogPosting","headline":"Example article",'
                    '"description":"A useful example","datePublished":"2026-12-25","dateModified":"2027-01-01",'
                    f'"mainEntityOfPage":"{url}"' + '}</script>')
        self.assertEqual(check_page(page, url, "index"), [])
        page.h1_text = "Different article"
        self.assertIn("BlogPosting headline must match the visible H1", check_page(page, url, "index"))

    def test_image_sitemap_uses_visible_article_lead(self):
        page = Page('<article><img src="../assets/lead.svg" alt="Diagram of a workflow"></article>')
        urls = article_image_urls({"articles/example.html": page})
        self.assertEqual(urls, {"articles/example.html": "https://graymatterdigitalsolutions.com/assets/lead.svg"})
        sitemap = render_sitemap(["articles/example.html"], urls)
        self.assertIn('xmlns:image="http://www.google.com/schemas/sitemap-image/1.1"', sitemap)
        self.assertIn("<image:loc>https://graymatterdigitalsolutions.com/assets/lead.svg</image:loc>", sitemap)

    def test_article_assets_detect_base64_text_and_missing_alt(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "assets").mkdir()
            (root / "assets" / "cover.jpg").write_text("/9j/Base64IsNotAJpeg")
            url = "https://graymatterdigitalsolutions.com/assets/cover.jpg"
            page = Page('<article><img src="/assets/cover.jpg" alt=""></article>'
                        f'<meta property="og:image" content="{url}">'
                        f'<meta name="twitter:image" content="{url}">'
                        '<meta property="og:image:type" content="image/jpeg">'
                        '<meta property="og:image:width" content="1200">'
                        '<meta property="og:image:height" content="630">'
                        '<meta property="og:image:alt" content="A cover">'
                        '<meta name="twitter:image:alt" content="A cover">')
            errors = check_article_assets(root, "articles/example.html", page)
            self.assertTrue(any("descriptive alt text" in error for error in errors))
            self.assertTrue(any("valid JPEG" in error for error in errors))

    def test_broken_fixture(self):
        page = Page('<title>Services</title><h1>Services</h1><meta name="robots" content="noindex">'
                    '<script type="application/ld+json">{invalid}</script>')
        errors = check_page(page, "https://graymatterdigitalsolutions.com/services", "index")
        self.assertEqual(len(errors), 5)
        self.assertTrue(any("Invalid JSON-LD" in error for error in errors))

    def test_internal_links_use_canonical_routes(self):
        with TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "services.html").touch()
            (root / "index.html").touch()
            target = Page('<h1 id="offer">Services</h1>')
            routes = {"/services": "services.html", "/": "index.html"}
            pages = {"services.html": target, "index.html": Page('<h1 id="top">Home</h1>')}
            clean = Page('<a href="/services?goal=grow#offer">Offer</a><a href="/">Home</a><a href="#top">Top</a>')
            self.assertEqual(check_links(root, "index.html", clean, routes, pages), [])
            legacy = Page('<a href="services.html?goal=grow#offer">Offer</a><a href="index.html">Home</a>')
            errors = check_links(root, "index.html", legacy, routes, pages)
            self.assertEqual(len(errors), 2)
            self.assertTrue(all("Noncanonical internal link" in error for error in errors))
