# After Action Report for ChatGPT: Gray Matter Website Sales Path

**Date:** 21 December 2026
**Written for:** an AI assistant (ChatGPT) picking up this work without access to the earlier conversation. Everything it needs is in this file.
**Pull request:** https://github.com/WGLewis0721/Graymattertechllc-/pull/61, branch `seo/website-sales-path`, merged to `main` by squash
**Long-form report:** `docs/agency-ops/WEBSITE_SALES_PATH_AAR.md` in the same repository

---

## 1. Context

| Item | Detail |
|---|---|
| Business | Gray Matter LLC (Gray Matter Digital Solutions), founder-led by William Lewis, Montgomery, Alabama. Serves local and remote clients |
| Site | graymatterdigitalsolutions.com |
| Repository | `WGLewis0721/Graymattertechllc-` on GitHub |
| Stack | Static HTML, CSS and vanilla JavaScript. No framework, no build step, no npm dependencies |
| Hosting | Cloudflare Workers static assets (`wrangler.jsonc`). One small Worker route, `/api/site-events`, records conversion events |
| Deploy | Cloudflare Workers Builds is connected to GitHub. A push to `main` runs `wrangler deploy` and updates production. Other branches upload a preview version only |
| Fonts and colours | Manrope (headings), Inter (body). Paper `#F7F4ED`, ink `#152238`, blue `#2F64D6`, gold `#F3C969` |
| Shared markup | The header, mega menu, mobile menu and footer are copied into every HTML page. Change them on every page at once with a script. `pay.html` has its own simple nav |

### Rules the site follows

1. **Never invent business facts.** Testimonials, client names, statistics, certifications, prices, guarantees and results come from the owner or existing pages, or they stay out.
2. **`pricing.html` is the only source of prices.** Website packages: Essential Site from $750, Business Site from $1,500, Full Platform from $3,000. There is no "Most Popular" badge, because nothing backs it up.
3. **Proof uses one format:** client need → what was built → what customers can do now → verified status or limitation. Previews and concepts are labelled as such.
4. **Two buyer paths stay apart.** Small-business pages use plain language. AWS, DevOps and contract language lives on `cloud-consulting.html` and the government page.
5. Accessibility (WCAG 2.2 AA), visible focus, reduced-motion support, and no sideways scrolling at 375px.

---

## 2. Objective

Make the site lead with **website sales to Montgomery small businesses**,
while keeping automation, security, backup and technology support one click
away. A second round then fixed the two items blocking release: the client
agreement, and landing pages for words the new headline promises.

### Owner decisions

| Question | Decision |
|---|---|
| Homepage | Website hero first. The guided "Build My Plan" funnel moves lower and handles every other service |
| Navigation | Websites · Work · Pricing · Other Services · About · Start a Project |
| Website proof | Mirror Finish Detailing (live), Greater Mt. Olive AME Zion Church (preview build), 36 Chambers (concept) |
| Primary call to action | "Request a Website Plan": a short form, prefilled from the page the visitor came from |
| Headline | "I build ___ for ___", where each blank rotates on its own timer: websites, apps, AI solutions, automations, workflows / small businesses, hustlers, organizations, government, churches |
| Agreement | Rewrite to current business practice without overcomplicating it for the customer |
| Landing pages | Give "apps", "AI solutions" and "government" visitors a page. Consolidate where it makes sense |

---

## 3. What was delivered

### Round 1: website sales path

- **Navigation and footer** replaced on all pages except `pay.html`. "Other Services" is a mega menu.
- **Homepage (`index.html`)**: rotating headline with a pause button and a single, stable sentence for screen readers. Then the website packages, website proof, founder credibility, and the guided funnel for other services. The audience grid is now "Businesses and Organizations Like Yours".
- **Business Websites page (`services/business-websites.html`)**: nine sections in a fixed order. Offer, who it is for, optional configurator, packages, approved work, process, ownership and support, buying questions, final action.
- **Contact form**: `?service=business-websites&package=starter|business|growth` prefills the service and the package.
- **Measurement**: `website_plan_click` (clicks on elements marked `data-track="website-plan"`) and `website_inquiry_success` added to the Worker's event allowlist and its test.
- **Five conflicting facts fixed**:
  - Premium revisions: the agreement said unlimited, pricing said 3. Now 3.
  - Three-payment threshold: the agreement said $800, pricing said above $3,000. Now above $3,000.
  - Business package listed Google Business Profile and email setup, which pricing doesn't include. Removed.
  - The "Most Popular" badge was unsupported. Removed.
  - The README said GitHub Pages. It now says Cloudflare Workers.
  - These were fixed across the agreement, SOPs, the delivery templates and the quote playbook.

### Round 2: agreement and landing pages

**Client agreement (`agreement.html`)**: plain language, a six-point
"Short Version" at the top, then 13 numbered sections with a table of
contents. The numbers did not change: 50% deposit and the balance before
launch, an optional three-payment split above $3,000, invoices due in 5
business days, a $25 weekly late fee after 7 days, revision rounds of 1, 2
and 3 by package, 14 days of free bug fixes, mediation before any other
step, and Alabama law.

New or changed terms (**owner review still pending**):

| § | Term | Before |
|---|---|---|
| 1 | Covers every project type, not only websites | Website design only |
| 2 | Monthly plans billed at the start of each month and cancellable before the next | Not covered |
| 5 | Gray Matter tells the client promptly if a date slips | Not covered |
| 6 | Gray Matter keeps its tools, templates and code; the client gets a permanent licence to use them in their project | Not covered |
| 7 | Account access by user invitation, not shared passwords; removed at handoff | Not covered |
| 8 | Customer data and AI: the client owns its data, the proposal names any AI services used, a person reviews AI output, and nothing confidential goes into tools that train on it | Not covered |
| 10 | If Gray Matter ends a project, it refunds prepayment beyond the work done | Partial refund at Gray Matter's discretion |
| 11 | The exclusion of indirect losses protects both sides | Protected Gray Matter only |
| 13 | The agreement version in effect when the proposal is signed applies | Not covered |

**Landing pages**, consolidated by what the visitor needs:

| Headline word(s) | Page | Content |
|---|---|---|
| apps, AI solutions | `services/apps-and-ai.html` | What gets built, how AI is used, proof (APEX test-mode pilot, StudiGo beta, FundMatch demo), process, buying questions |
| government | `industries/government.html` | Two paths: cloud and security for agencies and prime contractors, and websites for local offices. Credentials are only those already on `cloud-consulting.html`. Civic proof: Alabama Votes, labelled as not run by or for a government office |
| churches, organizations | `industries/churches-nonprofits.html` | Visitor journey, common problems, what can be built, the church preview build |

The government page deliberately makes **no** claim about security
clearance, contract vehicles, SAM/UEI/CAGE registration or agency clients.

All three pages are linked from:
- the mega menu or footer on every page
- the homepage, `services.html` and `industries.html`
- the related service pages
- `sitemap.xml` and `ops/site_seo/pages.json`

The contact form preselects `custom-apps-ai` and `government`.

---

## 4. Verification

| Check | Result |
|---|---|
| `python ops/site_seo/check.py` (titles, single H1, canonicals, JSON-LD, links, sitemap) | 38 public pages, 32 sitemap URLs: pass |
| `python -m unittest discover -s ops/site_seo` | OK |
| `node --test ops/site_seo/test_site_events.mjs` | 5 pass, 0 fail |
| `python ops/tools/check_ops.py` | 0 problems |
| `python -m unittest discover -s ops/tests` | 13 tests OK |
| Browser QA (Chrome DevTools, 1440 and 375px) | No sideways scrolling, no console errors, contact preselects work |

---

## 5. Issues found and fixed during QA

| Issue | Fix |
|---|---|
| Headline words became active together | Each rotating slot keeps its own index |
| The phone call-to-action bar cut off "Request a Website Plan" | The Call button sizes to its label |
| Prices read "$750 STARTING AT" | The label moved above the number |
| FAQ icons got out of step | The old accordion script targets only `div.faq-item` |
| Numbered process steps showed a duplicate "1." marker | `.process-mini` drops the list marker |
| The "Prefer email?" line under closing calls to action sat off-centre on every page | Margin centred |
| A four-card problem grid left one orphan card | Exactly-four grids use 2 or 4 columns |
| Buttons on the new pages wrapped to two lines on phones | Shorter labels |
| `docs/ARCHITECTURE.md` page table cut mid-row by an earlier scripted edit | Restored |

---

## 6. Lessons

1. Terms live in several places: `pricing.html`, `agreement.html`, `sops.html`, `ops/delivery/templates/` and `docs/agency-ops/QUOTE_AND_INVOICE_PLAYBOOK.md`. Change one, check all. A script that compares them would stop drift.
2. Check a proof project's live content, not just its design. The church preview is full of placeholder content.
3. Every word in the headline needs a page to land on before it ships.
4. Scripted edits to shared markup or docs need a diff review. One offset error silently cut a table in half.
5. Rendered QA at two widths found nine defects that the automated checks could not see.

---

## 7. Open items

| # | Item | Owner |
|---|---|---|
| 1 | Review the agreement's new and changed terms (table in section 3), ideally with an Alabama attorney. The draft is now live | William |
| 2 | Run `python ops/site_seo/check.py --deployed` against production | Claude or William |
| 3 | Record a Search Console baseline for website search terms, then review `website_plan_click`, `website_inquiry_success` and inquiries at 30, 60 and 90 days | William |
| 4 | Replace the church preview's placeholder content: `example.com` giving link, 555 number, Gray Matter's phone, "123 Church Street", repeated video, invented names and figures. Do this before showing it to the church | William |
| 5 | Add SAM registration, UEI, CAGE or NAICS codes to the government page only once they exist | William |
| 6 | Convert the `pricing.html` FAQ to `<details>` so keyboards can open it | Backlog |
| 7 | Homepage location pill wraps to two lines at 375px | Backlog |
| 8 | Five `services.html` card buttons wrap to two lines at 375px (existed before this work) | Backlog |
| 9 | Remove `.nojekyll`, a GitHub Pages leftover | Backlog |

---

## 8. Key files

| File | Role |
|---|---|
| `index.html` | Homepage: rotating headline, packages, proof, funnel |
| `services/business-websites.html` | Website sales page |
| `services/apps-and-ai.html` | Custom apps and AI landing page (new) |
| `industries/government.html` | Government and public sector landing page (new) |
| `industries/churches-nonprofits.html` | Churches and community organizations landing page (new) |
| `agreement.html` | Client service agreement |
| `pricing.html` | The only source of prices |
| `contact.html` and `js/main.js` | Short form, `?service=` / `?package=` prefill, tracking, headline rotation |
| `worker/site-events.mjs` | Conversion event endpoint and allowlist |
| `css/style.css` | All site styles and tokens |
| `ops/site_seo/check.py` and `pages.json` | SEO validator and page list; `--write-sitemap` regenerates `sitemap.xml` |
| `docs/ARCHITECTURE.md` | Page architecture, navigation and rules |
