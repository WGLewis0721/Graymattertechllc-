# Article editorial and topic guide

## Reader-first internal links

- Never put SEO implementation terminology (including "backlink", "backlinks" or "internal link") in reader-facing prose or headings. Link naturally relevant words or article titles in the sentence itself.
- End with a concise **Related Articles** or **Read More** section linking to two or three genuinely relevant published articles. Preserve useful links already in the body. Do not add links solely to inflate their count.
- Write opinion pieces with a clear stance, confident voice and specific evidence. Distinguish facts, estimates and predictions; link primary sources where possible. Label speculative product renders as unofficial concepts.
- Keep reader needs first; use search-relevant words naturally, not keyword stuffing.

## Topic tags

Each article uses two to four relevant tags from the shared taxonomy, not arbitrary new variants. The article header contains a visible navigation row after the author/date. The index card contains the same tag IDs in its space-separated `data-article-tags` attribute and a clickable topic row outside the main card link. Add the CSS link to the article head.

```html
<link rel="stylesheet" href="../css/article-topics.css" />
<nav class="article-topics" aria-label="Article topics">
  <a class="article-topic" href="/articles/?tag=ai-hardware">AI Hardware</a>
  <a class="article-topic" href="/articles/?tag=opinion">Opinion</a>
</nav>
```

Article index card pattern, inside the appropriate existing group:

```html
<li class="art-card article-topic-card" data-article-tags="ai-hardware opinion">
  <a href="/articles/example"><img src="..." alt="..." loading="lazy" /><span class="art-tag">Opinion</span><h3>Article title</h3></a>
  <div class="article-topics">
    <a class="article-topic" href="/articles/?tag=ai-hardware">AI Hardware</a>
    <a class="article-topic" href="/articles/?tag=opinion">Opinion</a>
  </div>
</li>
```

The filter reads the `tag` query parameter (e.g. `/articles/?tag=ai-hardware`). The article index lists every article in static HTML, so readers and crawlers can reach all article pages without JavaScript. Query variants share the canonical article index URL; do not add them to the sitemap.

| Slug | Display label |
| --- | --- |
| `ai-agents` | AI Agents |
| `ai-hardware` | AI Hardware |
| `ai-industry` | AI Industry |
| `automation` | Automation |
| `computer-performance` | Computer Performance |
| `future-of-work` | Future of Work |
| `opinion` | Opinion |
| `private-ai` | Private AI |
| `prompting` | Prompting |
| `seo-aeo` | SEO & AEO |
| `small-business` | Small Business |
| `web-app-design` | Web & App Design |

Add a new topic only when it is meaningfully different and will support multiple articles. If needed add its filter link to `articles/index.html` with the matching `data-topic-filter` slug.

For the upcoming AI console wars article, use `ai-hardware ai-industry ai-agents opinion`. This is a tagging recommendation, not an instruction to publish before the render is finished.

## Publication checklist

- Link to the extensionless canonical routes (e.g. `/services/business-websites`, `/articles/example`, `/articles/`). Preserve topic query parameters and fragments; never link to redirecting `.html` addresses.

- Article page, accurate metadata, canonical, schema, useful image alt text, and source attribution.
- Article index card with matching topic tags and natural related-reading links.
- Add the canonical route to `ops/site_seo/pages.json`, regenerate `sitemap.xml` with `python3 ops/site_seo/check.py --write-sitemap`, and run the validator before publishing.
- Preserve existing navigation, branding, and deployment flow; test mobile, desktop and links.
