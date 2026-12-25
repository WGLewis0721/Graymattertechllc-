# Gray Matter — Digital & Technology Solutions

A static, multi-page business website for **Gray Matter LLC**, a digital and
technology solutions company serving small businesses, entrepreneurs, and
technical organizations.

https://graymatterdigitalsolutions.com/

> **Tell us what needs to change. We figure out the technology.**
> Grow. Save. Protect. Get it handled.

The homepage leads with **small business websites** — packages, approved
work, and a short prefilled request form. Below that, a **guided menu funnel**
covers every other service: choose the result you want, see only the starting
points that fit it, toggle compatible options, and review one plan before
anything begins. `docs/ARCHITECTURE.md` is the full
description of that direction, the state model, and the rules — read it
before changing the funnel.

## Pages

| File | Description |
|------|-------------|
| `index.html` | Home — websites hero, website packages (`#websites`), website work (`#website-work`), three illustrated paths, a three-step process, service area, latest articles, CTA |
| `services/business-websites.html` | The website sales page — offer, packages, approved work, process, ownership, buying questions |
| `services/ai-consulting.html` | AI consulting for small business in Montgomery: what it does, solutions, process, local coverage, questions |
| `services/apps-and-ai.html` | Custom apps and AI tools — what gets built, how AI is used, app proof, process, buying questions |
| `services.html` | The full service catalog as problem → outcome cards |
| `articles/*.html` | Article index and fifteen guides on AI workflows, prompting, AEO, automation, and website and app design |
| `service-area.html` | One local page covering Montgomery, the River Region, Auburn, and Huntsville |
| `industries.html` · `industries/*.html` | Who We Help index, nine industry pages, and two organization pages (churches and community groups; government and public sector) |
| `process.html` | How We Work — the ten-stage "Tech Fit to Completion" roadmap |
| `about.html` | Founder credentials, how the work runs, the two buyer paths, contact details |
| `cloud-consulting.html` | Cloud infrastructure, cloud security, DevOps, and contract consulting — the separate technical buyer path |
| `pricing.html` | Website package pricing, add-on pricing, comparison matrix, FAQ |
| `start-a-project.html` | Two parts: contact details, then the guided plan funnel (`#build-my-plan`), whose last step is the send form. `/contact` redirects here |
| `agreement.html` | Client service agreement — plain-language summary plus thirteen numbered sections |
| `portfolio.html` | Work page: two approved case studies (`GM_DATA.caseStudies`, pre-rendered for crawlers and re-rendered by `js/main.js`), plus the founder's products, films and systems |
| `sops.html` | Documented client-journey standard operating procedures |

## Tech stack

- **HTML5, CSS3, vanilla JavaScript** — no frameworks, no build tools, no npm dependencies
- **Google Fonts** — Manrope (headings) + Inter (body) via CDN
- **Font Awesome 6** — icons via CDN
- Static files served by Cloudflare Workers static assets, plus one small Worker route for conversion events

## File structure

```
/
├── index.html              # home — hosts the guided menu funnel
├── services.html  process.html  about.html  cloud-consulting.html
├── pricing.html   start-a-project.html  agreement.html  portfolio.html  sops.html
├── industries.html
├── industries/             # eleven audience pages
├── services/               # eleven service detail pages
├── css/
│   ├── style.css           # site styles and design tokens
│   └── funnel.css          # funnel styles (start-a-project.html only)
├── js/
│   ├── data.js             # site content architecture (services, industries, packages…)
│   ├── main.js             # site behaviour (nav, form, accordions, configurators)
│   ├── funnel-data.js      # FUNNEL CONFIGURATION — the single place to edit the menu
│   ├── funnel.js           # funnel behaviour and state machine
│   └── plan-intake.js      # puts the built plan into the send form
├── docs/
│   ├── ARCHITECTURE.md     # direction, architecture, and the rules
│   └── screenshots/        # funnel states, mobile and desktop
├── assets/                 # approved brand, service, social, and process artwork
├── robots.txt  sitemap.xml  .nojekyll
```

## Design system

| Token | Value |
|-------|-------|
| Paper (page background) | `#F7F4ED` |
| Ink (text / dark panels) | `#152238` |
| Blue (accent) | `#2F64D6` |
| Sky (supporting surface) | `#EDF1F8` |
| Mint | `#B8E1D0` |
| Gold | `#F3C969` |
| Coral | `#E9785D` |
| Line (borders) | `#D5DBE4` |

Headings use Manrope, body copy uses Inter. Card radius `20px`, control
radius `12px`, panel radius `28px`. Approved logo assets live in
`assets/gray-matter-media-package/brand/approved-reference/` — never
substitute another logo.

## The funnel

```
outcome  →  starting point  →  compatible options  →  plan  →  inquiry
```

* `js/funnel-data.js` holds **every** funnel label, mapping, inclusion,
  displayed price, displayed timeline, guidance label, guided-question rule,
  and checkout URL. Editing that one file changes the menu.
* `js/funnel.js` renders it and owns the state machine. State lives in
  memory, in `sessionStorage['gm-funnel-v1']`, and in the URL query string,
  so Back and reload keep a customer's progress. Nothing reloads the page.
* Fast lanes — *I Know What I Need*, *Recommend It for Me*, *My Plan*,
  *Start Now* — stay available at every step, and *Start Now* works
  straight from any starting-point card.
* Without JavaScript the funnel container falls back to a crawlable list of
  every outcome and starting point, linked to the service pages.

## Content architecture

`js/data.js` remains the source of truth for the rest of the site:

| Collection | Drives |
|------------|--------|
| `services` | service cards and related-service blocks |
| `outcomes` | inquiry-form goal chips |
| `websiteActions` / `automationTasks` / `opportunity*` / other option sets | the service-page configurators |
| `industries` | industry cards |
| `packages` | website package tiers |
| `caseStudies` | the case-study cards on the Work page (Mirror Finish and a labeled barbershop concept) |

Pages in a subdirectory set `<body data-root="../">` so `GM_DATA.url()`
resolves links correctly.

## Content rules

- **Never invent business facts** — no prices, timelines, limits,
  testimonials, popularity claims, performance claims, client names, or
  certifications that were not supplied.
- Services without approved public pricing display
  *"Price confirmed after a quick fit check"* and
  *"Timeline confirmed after a quick fit check"*.
- `pricing.html` is the only place that sets prices. The funnel reuses those
  exact values and never totals add-ons.
- A function that belongs to one package is described as belonging to that
  package, never as universally included. Ordinary required website
  functionality is an inclusion, not an upsell.
- Example figures (the cost-cleanup bill, the checkup report card) carry an
  "illustrative" label and a disclaimer.

## Payments

There is no payment processing in this repository and no fake checkout.
`GM_FUNNEL.checkout.links` in `js/funnel-data.js` is the only place a real
payment or deposit URL belongs; every entry ships empty, and while it is
empty the plan's primary action is **Send My Plan** through the existing
inquiry form. See §5 of `docs/ARCHITECTURE.md`.

## Running locally

No build step. Serve the root:

```bash
python3 -m http.server 8080
# or
npx http-server -p 8080 -c-1
```

## Deployment

Cloudflare Workers with static assets (`wrangler.jsonc`, Worker name
`graymattertechllc`), connected to this GitHub repository through Workers
Builds:

- A push to `main` runs `wrangler deploy` and updates production.
- A push to any other branch runs `wrangler versions upload`, which creates a
  preview version without touching production.

The Worker (`worker/site-events.mjs`) runs only for `/api/site-events`; every
other request is served as a static file. `.assetsignore` keeps git metadata,
the Worker source and `ops/site_seo/` out of the uploaded assets.

GitHub Actions (`.github/workflows/site-validation.yml`) runs the SEO
validator and the site tests on changes to site files. After a release, run
`python ops/site_seo/check.py --deployed` (see `ops/site_seo/README.md`).

## Open items

- Approved prices and timelines for the ten services that currently show the
  fit-check wording (listed in `docs/ARCHITECTURE.md` §8).
- Real checkout or deposit links for the two website plans.
- More case studies for `GM_DATA.caseStudies`, only with written client permission.

## App design and development library

**[Reusable App Design & Development Library](app-design/README.md)** is a practical reference for new Gray Matter web/SaaS and SwiftUI apps. It also includes a [reference-driven ChatGPT website design workflow](app-design/WEBSITE_DESIGN_WORKFLOW.md) and [client website brief](app-design/templates/WEBSITE_BRIEF.md). It includes a verified 13-source UI catalog, design and motion standards, platform playbooks, security and release guidance, AI coding prompts, and reusable product/feature/release templates.

This is **documentation only**. The business website remains static HTML/CSS/JS with no component libraries installed. For a new app, copy **app-design/** into an independently scaffolded project or create a dedicated app-starter template.

Reusable [Spread-derived design practices](app-design/UX_REVIEW_AND_SPEC_PROTOCOL.md) cover editorial artwork, tactile interactions, adaptive device testing, vetted native references and stricter design specifications. They are documentation-only and do not alter the live website.

Reusable [Arooma-derived creative production methods](app-design/CREATIVE_ASSET_PRODUCTION.md) cover layered AI artwork, source/licensing manifests, [genuine cinematic media](app-design/ANIMATED_MEDIA_PIPELINE.md), [object-first native interactions](app-design/OBJECT_FIRST_NATIVE_PATTERNS.md) and [UI automation evidence](app-design/UI_AUTOMATION_AND_EVIDENCE.md). They are reference-only; Arooma's brand assets and the live Gray Matter website remain unchanged.

Reusable [Listening Room-derived build practices](app-design/CASE_STUDY_LISTENING_ROOM.md) cover [premium scroll-driven promo sites](app-design/IMMERSIVE_SCROLL_HERO_SITES.md), [recurring editions and client concept review](app-design/EDITION_SYSTEM_FRAME_AND_SKIN.md), [gated content and digital passes](app-design/GATED_CONTENT_AND_DIGITAL_PASS_PATTERN.md), [zero-training UX](app-design/ZERO_TRAINING_UX.md), [static-site plumbing and a deploy gate](app-design/STATIC_SITE_PLUMBING_AND_DEPLOY_GATE.md), [scripted web QA](app-design/WEB_QA_BY_ASSERTION.md) and a [register of real build lessons](app-design/BUILD_LESSONS_REGISTER.md). They are documentation-only; that project's brand, names and artwork were not copied, and the live Gray Matter website remains unchanged.

**New required workflow:** [Design-to-Build Contract](app-design/DESIGN_TO_BUILD_CONTRACT.md) requires a visual brand board, functional UI kit, every requested screen, integrated code and evidence. The [app starter](app-starter/README.md) now accepts named pages via --screens and scaffolds the required designs and validation checks. Scaffolding does not itself build the finished pages.

**New: Create / Upgrade / Export / Correct.** The [expanded design workflow](app-design/UPGRADE_AND_CORRECTIVE_WORKFLOW.md) now includes an approved pre-build plan/spec, inspected sources and inspirations, actual draft SVG/PNG wireframe export, a non-destructive existing-site screenshot audit, before/after PNG comparisons and release-blocking corrective QA. These are isolated starter and library changes; the live Gray Matter business website is untouched.

## Reusable Web and iOS App Starters

[App Starter](app-starter/README.md) includes separate React/TypeScript and native SwiftUI examples, a clean new-project generator, testing guidance and Codemagic compile configuration. It reuses [app-design/](app-design/README.md) as the single design and development knowledge library. These sources are isolated from the production marketing website and do not add frameworks to it.

## Internal operations (not part of the website)

**[ops/](ops/README.md)** is Gray Matter's internal operating system: a marketing content engine with a Muse posting queue, a lead intelligence system with morning and afternoon outreach campaigns, and a delivery factory with nine service starter kits and a quote-to-handoff template set. Nothing in `ops/` is linked from the site. Lead and client data are kept out of this public repository by design. The AI video pipeline notes formerly in `ai-video-unified` now live in [ops/marketing/video/](ops/marketing/video/README.md).

## Essential Agency Starter Kit (Haiku → Fable)

Start with the [Essential Agency Starter Kit](docs/agency-ops/ESSENTIAL_AGENCY_STARTER_KIT.md) for the lean client journey (discovery → quote → approval → delivery → invoice → handoff). Haiku should then follow the [Foundation Handoff](docs/agency-ops/HAIKU_FOUNDATION_HANDOFF.md) to inventory existing assets and prepare only what is missing for Fable. Documentation-only; the live website and production integrations stay unchanged.

The working tools for that journey (quotes, invoices, starter kits, lead outreach) live in [ops/](ops/README.md); `docs/agency-ops/` holds the earlier planning notes.
