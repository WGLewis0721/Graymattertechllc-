# After Action Report: Website Sales Path

**Date:** 21 December 2026
**Branch:** `seo/website-sales-path`, cut from `main` at `f672dcc`
**State:** merged to `main` through [PR #61](https://github.com/WGLewis0721/Graymattertechllc-/pull/61) on 21 December 2026. A version for ChatGPT is in [WEBSITE_SALES_PATH_AAR_CHATGPT.md](WEBSITE_SALES_PATH_AAR_CHATGPT.md).

## 1. Objective

Make graymatterdigitalsolutions.com lead with website sales to Montgomery
small businesses, as the pasted website-sales plan set out, while keeping
automation, security, backup and technology support one click away.

Owner decisions taken at the start:

| Question | Decision |
|---|---|
| Homepage | Website hero first; guided funnel moves lower for other services |
| Navigation | Websites · Work · Pricing · Other Services · About · Start a Project |
| Proof | Mirror Finish (live), Greater Mt. Olive AME Zion Church (preview), 36 Chambers (concept) |
| Primary CTA | Short prefilled form: "Request a Website Plan" |

Added during the session: a rotating headline (service and audience words
that change on their own), and fixes for five facts that disagreed between
pages.

## 2. What was delivered

**Navigation and footer (30 pages).** One script replaced the header,
mega menu and mobile menu on every page that shares them, so all pages
match. `pay.html` keeps its own simple nav. Client Payments moved to the
footer and the mobile menu.

**Homepage.** Section order is now: hero, proof bar, website packages
(`#websites`), website work (`#website-work`), founder credibility, the
guided funnel ("Need More Than a Website?"), how it works, who we help,
and a final CTA. Three sections were removed: Recognition, Before & After,
and Prefer to Browse.

**Rotating headline.** "I build [websites · apps · AI solutions ·
automations · workflows] for [small businesses · hustlers · organizations ·
government · churches] in Montgomery."
- The two word slots change on different timers (2.6s and 3.7s), so any
  service can appear with any audience.
- Each slot is sized to its longest word, so nothing on the page moves.
- Screen readers hear one fixed sentence that lists every option.
- A pause button meets the WCAG rule for motion that keeps playing. The
  rotation also stops when the headline is off screen or the tab is hidden.
- With reduced motion turned on, the static headline shows.
- The HTML that search engines read says "I build websites for small
  businesses in Montgomery."

**Business Websites page** (`services/business-websites.html`), in the
plan's reading order:
1. Offer and action
2. Who it is for
3. Optional configurator
4. Packages
5. Approved work
6. Process
7. Ownership and support
8. Buying questions (native `<details>` FAQ)
9. Final action

Each work example uses the format need → built → can do now →
status or limitation.

**Conversion path.**
- Every website CTA opens
  `contact.html?service=business-websites&goal=get-more-customers`.
- A link from a package card adds `&package=starter|business|growth`,
  which prefills the message with that package.
- Two new analytics events: `website_plan_click` and
  `website_inquiry_success`. They are on the Worker's allowlist and
  covered by a test.

**Fact conflicts fixed.** `pricing.html` was treated as the source of
truth, as `docs/ARCHITECTURE.md` names it the only page that sets prices
and terms.

| Conflict | Fixed in |
|---|---|
| Premium revisions: unlimited → 3 rounds | `agreement.html`, `sops.html`, website starter kit |
| Three-payment threshold: $800 → above $3,000 | `agreement.html`, quote and proposal templates, quote playbook, foundation inventory |
| Business tier listed Google Business Profile and email setup | `services/business-websites.html`, starter kit |
| "Most Popular" badge without sales data | `css/style.css` (now "Recommended", on both pricing views) |
| Docs said GitHub Pages | README, ARCHITECTURE, Copilot instructions (deploy confirmed in the Cloudflare account) |

"Last Updated" on the agreement and the SOPs is now December 2026.

**Documentation.** `docs/ARCHITECTURE.md` (navigation, homepage role,
website CTA rule, proof format), `README.md` (pages, hosting, deploy),
`ops/site_seo/README.md` (the new events).

## 3. Verification

| Check | Result |
|---|---|
| `python ops/site_seo/check.py` | 35 public pages and 29 sitemap URLs validated |
| `python -m unittest discover -s ops/site_seo` | OK |
| `node --test ops/site_seo/test_site_events.mjs` | 5 pass, 0 fail |
| `python ops/tools/check_ops.py` | 0 problems |
| `python -m unittest discover -s ops/tests` | 13 tests OK |
| Browser QA, home and Business Websites | 1440, 1024 and 375px: no sideways scrolling, no console errors |
| Headline | Independent rotation seen over 20s; height steady; pause holds; reduced motion shows the static text |
| Contact prefill | `?package=business` fills "Business Site (from $1,500)" |

## 4. Issues found and fixed during QA

| Issue | Cause | Fix |
|---|---|---|
| Headline words stuck active together | A delayed callback read the counter after it had already moved on | Each slot keeps its own index |
| Phone CTA bar cut off "Request a Website Plan" | Call and request buttons split the bar 50/50 | Call button sizes to its label |
| Prices read "$750 STARTING AT" | Label came after the number | Label moved above the number |
| FAQ icon got out of step on the website page | Old accordion script also caught the new `<details>` items | Script now targets `div.faq-item` only |
| "AL" alone on the last line of the H1 | Normal word wrapping | Non-breaking space in "Montgomery, AL" |
| Pause button covered "businesses" on phones | Button placed for desktop line height | Mobile position and size of its own |
| Scrollbar visible in the church screenshot | Captured with the page scrollbar showing | Re-cropped |

## 5. What went well

- One script changed the header and footer on all 30 pages identically,
  which avoided hand-editing errors.
- Every business fact traced to `pricing.html`, the agreement, or an
  owner decision. The plan's "River Region" service area was left out
  because nothing published supports it.
- Checking each section in the browser at three widths found seven
  defects that the automated checks could not see.
- The deploy setup was confirmed in the Cloudflare account before the
  README was rewritten.

## 6. What did not go well

- **Church preview content.** The GME preview build is full of
  placeholder content:
  - The giving link points to `example.com`.
  - The text-to-give number is a 555 number.
  - The church phone listed is Gray Matter's own number.
  - The address is "123 Church Street".
  - Every sermon video is the same joke video.
  - Pastor names and attendance figures are invented.

  It is labeled "Preview build" and links only to its source code.
- **Test tooling.** Neither Python nor Node Playwright was installed, and
  another session's dev server held the folder. QA ran through the Chrome
  DevTools connection against `file://` pages instead.
- **Conflicts surfaced late.** The five conflicting facts were already
  live before this work started. Nothing checks that the agreement,
  pricing page and templates agree.

## 7. Lessons

1. Keep `pricing.html` as the one source of terms. When it changes, also
   check `agreement.html`, `sops.html`, `ops/delivery/templates/` and
   `docs/agency-ops/QUOTE_AND_INVOICE_PLAYBOOK.md`. A check script that
   compares them would stop this from happening again.
2. Look at a proof project's live content before publishing it, not just
   its design.
3. Rotating text needs three things from the start: fixed-size slots, one
   stable sentence for screen readers, and a way to pause.
4. Claims in the headline need somewhere to land. The headline said
   "apps", "AI solutions" and "government" before any page described
   them. Fixed in the follow-up (section 10).

## 8. Open items

| # | Item | Owner | When |
|---|---|---|---|
| 1 | Review the rewritten agreement, especially the new and changed terms in section 10, ideally with an Alabama attorney | William | Before merge |
| 2 | Commit, open a PR, review the branch preview | William / Claude on request | Next |
| 3 | Record a Search Console baseline (impressions, clicks, queries for website terms) | William | Before deploy |
| 4 | After release: `python ops/site_seo/check.py --deployed`, then 30/60/90-day reviews of `website_plan_click`, `website_inquiry_success` and inquiries | William | Release +0/30/60/90 days |
| 5 | Replace the GME placeholder content, then link the live preview | William | Before showing it to the church |
| 6 | ~~Decide where "apps", "AI solutions" and "government" visitors should land~~ Done: see section 10 | — | Done |
| 7 | The `pricing.html` FAQ uses div-based items that keyboards cannot open; convert it to `<details>` like the website page | Claude on request | Backlog |
| 8 | The homepage eyebrow pill wraps to two lines at 375px | Claude on request | Backlog |
| 9 | `.nojekyll` is left over from GitHub Pages and does nothing on Cloudflare | Claude on request | Backlog |
| 10 | Government page: add SAM registration, UEI, CAGE or NAICS codes only once they exist. The page makes no such claim today | William | When registered |
| 11 | Five `services.html` card buttons wrap to two lines at 375px (existing before this work) | Claude on request | Backlog |

## 9. Deploy note

Cloudflare Workers Builds is connected to the GitHub repository:

- A push to `main` runs `wrangler deploy` and updates production.
- A push to any other branch runs `wrangler versions upload`, which makes a
  preview version only.

Pushing this branch is safe for review. Merging it to `main` publishes the
site.

## 10. Follow-up: agreement rewrite and landing pages

### Agreement

`agreement.html` was rewritten in plain language. A six-point "Short
Version" sits at the top, followed by thirteen numbered sections with a
table of contents. Every number still matches `pricing.html`, `sops.html`
and `ops/delivery/templates/`: 50% deposit, three payments above $3,000,
invoices due in 5 business days, $25 weekly late fee after 7 days, 1/2/3
revision rounds, 14-day bug fixes, mediation, Alabama law.

New or changed terms the owner should confirm:

| Section | Term | Before |
|---|---|---|
| 1 | Covers every project type, not only websites | Website design only |
| 2 | Monthly plans billed at the start of each month; cancel before the next month | Not covered |
| 5 | Gray Matter tells the client promptly if a date slips | Not covered |
| 6 | Gray Matter keeps its tools, templates and code; the client gets a permanent license | Not covered |
| 7 | Access by user invitation, not shared passwords; removed at handoff | Not covered |
| 8 | Customer data and AI: client owns its data; the proposal names any AI services; a person reviews AI output; no confidential data in tools that train on it | Not covered |
| 10 | If Gray Matter ends the project, it refunds prepayment beyond the work done | Partial refund at Gray Matter's discretion |
| 11 | Exclusion of indirect losses applies to both sides | Applied to Gray Matter only |
| 13 | The version in effect when the proposal is signed applies | Not covered |

### Landing pages

| Headline word | Page |
|---|---|
| apps, AI solutions | `services/apps-and-ai.html` (one page: both are custom software) |
| government | `industries/government.html` (cloud work for agencies and prime contractors; websites for local offices) |
| churches, organizations | `industries/churches-nonprofits.html` |

All three are linked from the mega menu or footer on every page, the
homepage, `services.html`, `industries.html`, related service pages, the
sitemap and `pages.json`. The contact form preselects `custom-apps-ai` and
`government` from `?service=`.

The government page makes no claim about clearance, contract vehicles,
SAM/UEI/CAGE registration or agency clients. Its credentials are the ones
already published on `cloud-consulting.html`.

### Issues found and fixed during QA

| Issue | Fix |
|---|---|
| Numbered process steps showed a second "1." marker | `.process-mini` drops the list marker (also fixes the homepage and website page) |
| "Prefer email?" line under closing CTAs sat off-centre on every page | `.cta-email` margin centred |
| Four problem cards left one orphan on a row of three | Grids with exactly four cards use 2 or 4 columns |
| Main buttons on the new pages wrapped to two lines on phones | Shorter labels: "Describe Your Idea", "Discuss Your Project" |
| `docs/ARCHITECTURE.md` page table had been cut mid-row by an earlier edit | Rows restored |


Checks after the follow-up: `check.py` validated 38 public pages and 32
sitemap URLs; the site_seo, site-events and ops test suites all pass; the
new pages, agreement, home, Who We Help and Services were checked at 1440
and 375px with no sideways scrolling and no console errors.
