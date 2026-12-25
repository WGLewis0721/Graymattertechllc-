import { confirmationPath, sendConfirmation } from './inquiry-confirmation.mjs';

const events = new Set([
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
  fetch(request, env) {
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

    env.SITE_EVENTS.writeDataPoint({ blobs: [event, source], indexes: [event] });
    return new Response(null, { status: 204, headers: { 'Cache-Control': 'no-store' } });
  },
};
