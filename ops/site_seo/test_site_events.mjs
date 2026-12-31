import assert from 'node:assert/strict';
import test from 'node:test';
import worker from '../../worker/site-events.mjs';

const site = 'https://graymatterdigitalsolutions.com';
const endpoint = site + '/api/site-events';

function post(overrides = {}) {
  const headers = new Headers({
    Origin: site,
    'X-GM-Event': 'phone_click',
    'X-GM-Source': 'business_profile',
    ...overrides,
  });
  return new Request(endpoint, { method: 'POST', headers });
}

test('records only the event and source', () => {
  const points = [];
  const response = worker.fetch(post(), {
    SITE_EVENTS: { writeDataPoint: point => points.push(point) },
  });
  assert.equal(response.status, 204);
  assert.deepEqual(points, [{ blobs: ['phone_click', 'business_profile'], indexes: ['phone_click'] }]);
});

test('records the website plan events', () => {
  const points = [];
  for (const event of ['website_plan_click', 'website_inquiry_success']) {
    const response = worker.fetch(post({ 'X-GM-Event': event, 'X-GM-Source': 'other' }), {
      SITE_EVENTS: { writeDataPoint: point => points.push(point) },
    });
    assert.equal(response.status, 204);
  }
  assert.deepEqual(points.map(point => point.blobs[0]), ['website_plan_click', 'website_inquiry_success']);
});

test('accepts an empty request stream from the edge runtime', () => {
  const request = new Request(post(), { body: new Uint8Array(), duplex: 'half' });
  const response = worker.fetch(request, { SITE_EVENTS: { writeDataPoint() {} } });
  assert.equal(response.status, 204);
});

test('rejects invalid input without accessing the dataset', () => {
  const cases = [
    [new Request(endpoint), 405],
    [post({ Origin: 'https://example.com' }), 403],
    [post({ 'X-GM-Event': 'unrecognized' }), 400],
    [post({ 'X-GM-Source': 'unrecognized' }), 400],
    [new Request(post(), { body: 'unexpected content' }), 400],
  ];
  for (const [request, status] of cases) assert.equal(worker.fetch(request, {}).status, status);
});

test('delegates unmatched requests to the existing assets handler', () => {
  const request = new Request(site + '/missing-page?check=1');
  const response = new Response(null, { status: 404 });
  assert.equal(worker.fetch(request, { ASSETS: { fetch: received => {
    assert.equal(received, request);
    return response;
  } } }), response);
});

test('sends the old contact address to the project page', async () => {
  for (const path of ['/contact', '/contact.html', '/contact/']) {
    const response = await worker.fetch(new Request(site + path + '?service=ai-consulting'), {});
    assert.equal(response.status, 301);
    assert.equal(response.headers.get('Location'), '/start-a-project?service=ai-consulting');
  }
});

test('mirrors only allowed Cloudflare fields and respects privacy signals', async t => {
  const payloads = [];
  t.mock.method(globalThis, 'fetch', async (_, options) => {
    payloads.push(JSON.parse(options.body));
    return new Response(null, { status: 200 });
  });
  const env = { SITE_EVENTS: { writeDataPoint() {} } };
  const pending = [];
  const ctx = { waitUntil(task) { pending.push(task); } };
  const request = post({ 'X-GM-Event': 'page_view', 'X-GM-Page': 'test@example.org' });
  Object.defineProperty(request, 'cf', { value: { colo: 'ATL', httpProtocol: 'HTTP/2' } });
  assert.equal(worker.fetch(request, env, ctx).status, 204);
  worker.fetch(post({ 'Sec-GPC': '1' }), env, ctx);
  worker.fetch(post({ DNT: '1' }), env, ctx);
  worker.fetch(post({ 'X-GM-Event': 'release_check' }), env, ctx);
  await Promise.all(pending);
  assert.equal(payloads.length, 1);
  assert.equal(payloads[0].event, 'graymatter_page_view');
  assert.equal(payloads[0].properties.edge, 'ATL');
  assert.equal(payloads[0].properties.page, 'other');
  assert.equal(JSON.stringify(payloads).includes('@'), false);
});
