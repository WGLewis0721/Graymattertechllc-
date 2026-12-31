import { confirmationPath, sendConfirmation } from './inquiry-confirmation.mjs';

const events = new Set([
  'page_view',
  'business_profile_visit',
  'phone_click',
  'email_click',
  'inquiry_submit_attempt',
  'inquiry_submit_success',
  'inquiry_submit_error',
  'website_plan_click',
  'website_inquiry_success',
  'release_check',
]);
const sources = new Set(['business_profile', 'other']);
const productionOrigin = 'https://graymatterdigitalsolutions.com';

export default {
  fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (/^\/contact(?:\.html|\/)?$/.test(url.pathname)) {
      return new Response(null, { status: 301, headers: { Location: '/start-a-project' + url.search } });
    }
    if (url.pathname === confirmationPath) return sendConfirmation(request, env);
    if (url.pathname !== '/api/site-events') return env.ASSETS.fetch(request);
    if (request.method !== 'POST') {
      return new Response(null, { status: 405, headers: { Allow: 'POST' } });
    }
    if (url.origin !== productionOrigin || request.headers.get('Origin') !== productionOrigin) {
      return new Response(null, { status: 403 });
    }

    const event = request.headers.get('X-GM-Event');
    const source = request.headers.get('X-GM-Source');
    const hasContent = request.headers.has('Content-Type') || Number(request.headers.get('Content-Length')) > 0;
    if (!events.has(event) || !sources.has(source) || hasContent) {
      return new Response(null, { status: 400 });
    }

    // Only forward validated labels. Never forward form data, IP, URLs or headers.
    if (ctx && event !== 'release_check' && request.headers.get('Sec-GPC') !== '1' && request.headers.get('DNT') !== '1') {
      const page = request.headers.get('X-GM-Page');
      const category = ['home', 'services', 'pricing', 'portfolio', 'start-a-project', 'websites', 'articles', 'about'].includes(page) ? page : 'other';
      ctx.waitUntil(fetch('https://us.i.posthog.com/i/v0/e/', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          api_key: 'phc_kHcj4x6Y9HYm49u4PhBQKHqPcs5MgUs5i6zsSPR3FVRu',
          event: 'graymatter_' + event,
          distinct_id: crypto.randomUUID(),
          properties: {
            $process_person_profile: false, $geoip_disable: true,
            site: url.hostname, source, page: category,
            edge: request.cf?.colo || 'unknown',
            protocol: request.cf?.httpProtocol || 'unknown',
          },
        }),
      }).then(response => {
        if (!response.ok) console.error('PostHog rejected site event', response.status);
      }).catch(() => console.error('PostHog unavailable')));
    }
    env.SITE_EVENTS.writeDataPoint({ blobs: [event, source], indexes: [event] });
    return new Response(null, { status: 204, headers: { 'Cache-Control': 'no-store' } });
  },
};
