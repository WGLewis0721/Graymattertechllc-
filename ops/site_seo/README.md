# Public website checks

Run these from the repository root.

    python ops/site_seo/check.py
    python -m unittest discover -s ops/site_seo -v

Classify each public HTML page in pages.json. The index group determines
sitemap membership. The noindex group stays crawlable and carries a noindex
directive. outside_sitemap pages are publisher support pages whose existing
indexing policy is preserved.

Use root-relative canonical routes in internal links, including `/` and `/articles/` for index pages. Keep legacy `.html` redirects for established URLs, but do not generate new links to them. The source validator rejects noncanonical internal page links.

When a public page changes materially, update its date in `LAST_MODIFIED` in
`check.py`. Leave unchanged or unknown pages undated; do not stamp the whole
sitemap with the build date. After changing dates or the index group, regenerate
sitemap.xml. The generator also includes each article's visible lead image. The source checks validate local image paths, descriptive alt text, social-preview MIME and dimensions, and matching structured metadata.

    python ops/site_seo/check.py --write-sitemap

After the Cloudflare release, run the production checks and save the output
outside the website. This checks live canonical destinations, robots and sitemap
responses, redirect query preservation, and the missing-page status.

    python ops/site_seo/check.py --deployed

## Read conversion counts

The site's same-origin /api/site-events handler writes to the Cloudflare Workers
Analytics Engine dataset gray_matter_site_events. The only application
dimensions are the event name and the coarse first-touch source. Browser
requests omit cookies and referrers, and browsers sending Global Privacy
Control or Do Not Track do not emit these events. Normal page views remain
in Cloudflare Web Analytics.

Run this in the account's Analytics Engine SQL API or compatible query tool.

    SELECT blob1 AS event, blob2 AS source, SUM(_sample_interval) AS events
    FROM gray_matter_site_events
    WHERE timestamp >= NOW() - INTERVAL '28' DAY AND blob1 != 'release_check'
    GROUP BY event, source
    ORDER BY event, source

For a comparison, query the preceding 28 days separately. The profile-visit
event counts tagged first-touch browser tabs with storage available. A phone
or email tap is intent. An accepted form is a submission. website_plan_click
counts taps on Request a Website Plan; website_inquiry_success counts accepted
forms whose service is Business Websites. Use an authorized
business record separately to count qualified inquiries or booked calls.

## Customer confirmation email

After FormSubmit accepts an inquiry, js/main.js asks /api/inquiry-confirmation
to email the customer through Resend. It is off until the Worker has a
RESEND_API_KEY secret, and the sending domain must be verified in Resend. Use a
key limited to sending. FormSubmit's own auto-reply does not work with
background submissions or with reCAPTCHA off.

The email repeats only a first name and a known service, so the endpoint cannot
relay someone else's text. Requests are limited per visitor and per address.

    node --test ops/site_seo/test_inquiry_confirmation.mjs
