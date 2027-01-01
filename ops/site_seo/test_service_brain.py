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
        self.assertIn("calc(11.4px * var(--brain-font-scale, 1))",css)
        self.assertIn("letter-spacing: .1em",css)
        self.assertIn("brain-monogram-text",css)
        self.assertIn("curveLabel",script)
        self.assertIn("overlapDepth",script)
        self.assertIn("startOffset: '50%'",script)
        self.assertIn("item.turn.next",script)
        for selector in ('data-hero-flow','data-flow-goal','data-flow-solution','data-flow-result'):
            self.assertIn(selector,page)
        main=(ROOT/'js/main.js').read_text()
        self.assertIn('Private AI + Document Search',main)
        self.assertIn('Custom Apps + Client Portal',main)
        self.assertIn("'dominant-baseline': 'central'",script)

if __name__=='__main__': unittest.main()
