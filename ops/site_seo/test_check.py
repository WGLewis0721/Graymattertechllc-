import unittest

from check import Page, check_page, page_route, render_sitemap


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

    def test_broken_fixture(self):
        page = Page('<title>Services</title><h1>Services</h1><meta name="robots" content="noindex">'
                    '<script type="application/ld+json">{invalid}</script>')
        errors = check_page(page, "https://graymatterdigitalsolutions.com/services", "index")
        self.assertEqual(len(errors), 5)
        self.assertTrue(any("Invalid JSON-LD" in error for error in errors))
