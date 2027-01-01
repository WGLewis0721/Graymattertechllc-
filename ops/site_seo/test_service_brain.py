from pathlib import Path
import re, unittest

ROOT=Path(__file__).resolve().parents[2]
class ServiceBrainTests(unittest.TestCase):
    def test_logo_tracks_and_routes(self):
        page=(ROOT/'index.html').read_text()
        script=(ROOT/'js/service-brain.js').read_text()
        self.assertEqual(len(re.findall(r'data-brain-track="[^"]+"',page)),8)
        self.assertEqual(len(re.findall(r'data-closed="true"',page)),2)
        for service in (ROOT/'services').glob('*.html'):
            self.assertIn(f'/services/{service.stem}',page)
            self.assertRegex(script,rf"'{re.escape(service.stem)}(?:#private-ai)?'")
        self.assertNotIn('data-brain-pause',page)
        self.assertIn('data-brain-motion',page)
        self.assertIn('prefers-reduced-motion: reduce',script)
        self.assertIn('pointerenter',script)
        self.assertIn('requestAnimationFrame',script)
        self.assertIn('startOffset',script)
        self.assertIn('textPath',script)
        self.assertIn('service-brain.js',page)
        self.assertIn("Gray matter is brain tissue",page)
        css=(ROOT/'css/style.css').read_text()
        self.assertIn("--brain-guide: transparent",css)
        self.assertIn("calc(10.8px * var(--brain-font-scale, 1))",css)
        self.assertIn("letter-spacing: .1em",css)
        self.assertIn("brain-monogram-text",css)
        self.assertIn("repeatedPath",script)
        self.assertIn("item.turn.next",script)
        self.assertNotIn("curveLabel",script)
        self.assertIn("'dominant-baseline': 'central'",script)
        self.assertIn("data-flip-title",page)
        self.assertIn('data-flip="apps|AI solutions|automations|workflows"',page)
        self.assertIn('data-flip="hustlers|organizations|government|churches"',page)
        self.assertNotIn("data-hero-flow",page)
        main=(ROOT/'js/main.js').read_text()
        self.assertIn("Gray Matter builds",main)
        self.assertIn("const intervals = [2600, 3700]",main)
        self.assertIn("gm-motion-change",main)

if __name__=='__main__': unittest.main()
