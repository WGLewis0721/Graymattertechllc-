from pathlib import Path
from html.parser import HTMLParser
import re, unittest
from urllib.parse import urlparse, parse_qs

ROOT=Path(__file__).resolve().parents[2]
class ServiceOfferTests(unittest.TestCase):
    def test_each_service_has_outcome_setup_handoff(self):
        expected=set(['business-websites','apps-and-ai','business-opportunity-finder','workflow-automation','process-documentation','ai-consulting','backup-recovery','business-security','work-from-anywhere','pc-performance-protection','business-technology-checkup','technology-cost-cleanup','technology-partner'])
        files={p.stem:p.read_text() for p in (ROOT/'services').glob('*.html')}
        self.assertEqual(set(files),expected)
        catalog=(ROOT/'services.html').read_text()
        for slug,source in files.items():
            self.assertIn(f'id="{slug}"',catalog)
            section=re.search(r'class="[^"]*service-at-glance[^"]*".*?</section>',source,re.S).group()
            for key in ['What it is','Why it helps','How it is set up','What you get','After handoff']:
                self.assertIn(f'<dt>{key}</dt>',section,slug)
            self.assertIn('consultation=1&amp;step=send',section)
    def test_pricing_and_inactive_offer(self):
        source=(ROOT/'pricing.html').read_text()
        for amount in ('$199','$349','$499','$99','$50','$500','$229','$449','50%','within 30 days'):
            self.assertIn(amount,source)
        self.assertIn('id="custom-work"',source)
        self.assertIn('noindex, nofollow',(ROOT/'adopt-a-website.html').read_text())
        self.assertNotIn('/adopt-a-website',''.join((ROOT/f).read_text() for f in ['sitemap.xml','index.html','services.html','pricing.html','start-a-project.html']))
    def test_consultation_uses_existing_form(self):
        for file in ['index.html','services.html','pricing.html','start-a-project.html']:
            self.assertIn('/start-a-project?consultation=1&amp;step=send#build-my-plan',(ROOT/file).read_text())
        intake=(ROOT/'start-a-project.html').read_text()
        self.assertIn('name="consultation_availability"',intake)
        self.assertIn('name="request_type"',intake)
        self.assertIn('not a confirmed calendar booking',intake)
        self.assertIn('id="contact-form"',intake)
        self.assertIn('id="private-ai"',(ROOT/'services/apps-and-ai.html').read_text())
if __name__=='__main__': unittest.main()
