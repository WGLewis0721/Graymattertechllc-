import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import worker from '../../worker/site-events.mjs';
import { confirmationText, sendConfirmation } from '../../worker/inquiry-confirmation.mjs';

const site = 'https://graymatterdigitalsolutions.com';
const post = (body, headers = {}) => new Request(site + '/api/inquiry-confirmation', {
  method: 'POST',
  headers: { Origin: site, 'Content-Type': 'application/json', ...headers },
  body: typeof body === 'string' ? body : JSON.stringify(body),
});
const allow = { limit: async () => ({ success: true }) };
const env = { RESEND_API_KEY: 'test-key', CONFIRMATION_LIMIT: allow };
const inquiry = { name: 'Jordan Smith', email: 'Jordan@Example.com', service: 'ai-consulting' };

function recorder(status = 200) {
  const sent = [];
  const fetcher = async (url, options) => {
    sent.push({ url, ...options, body: JSON.parse(options.body) });
    return new Response('{}', { status });
  };
  return { sent, fetcher };
}

test('sends one plain confirmation to the customer', async () => {
  const { sent, fetcher } = recorder();
  assert.equal((await sendConfirmation(post(inquiry), env, fetcher)).status, 204);
  assert.equal(sent.length, 1);
  assert.deepEqual(sent[0].body.to, ['jordan@example.com']);
  assert.equal(sent[0].body.reply_to, 'graymattertechllc@gmail.com');
  assert.match(sent[0].body.text, /^Hi Jordan,/);
  assert.match(sent[0].body.text, /about AI Consulting/);
});

test('never repeats free text from the form', async () => {
  const { sent, fetcher } = recorder();
  await sendConfirmation(post({ name: 'http://bad.example', email: 'a@example.com', service: 'Buy now', description: 'SPAM' }), env, fetcher);
  assert.match(sent[0].body.text, /^Hi,/);
  assert.doesNotMatch(sent[0].body.text, /bad\.example|Buy now|SPAM/);
});

test('stays off without the key or the limiter', async () => {
  const { sent, fetcher } = recorder();
  assert.equal((await sendConfirmation(post(inquiry), { CONFIRMATION_LIMIT: allow }, fetcher)).status, 503);
  assert.equal((await sendConfirmation(post(inquiry), { RESEND_API_KEY: 'k' }, fetcher)).status, 503);
  assert.equal(sent.length, 0);
});

test('rejects other sites, bad input and extra recipients', async () => {
  const { sent, fetcher } = recorder();
  const status = async request => (await sendConfirmation(request, env, fetcher)).status;
  assert.equal(await status(post(inquiry, { Origin: 'https://example.com' })), 403);
  assert.equal(await status(post('not json')), 400);
  assert.equal(await status(post('null')), 400);
  assert.equal(await status(post({ email: 'a@example.com,b@example.com' })), 400);
  assert.equal(await status(post({ ...inquiry, name: 'x'.repeat(3000) })), 413);
  assert.equal(await status(new Request(site + '/api/inquiry-confirmation')), 405);
  assert.equal(sent.length, 0);
});

test('limits by visitor and by address', async () => {
  for (const blocked of ['ip:', 'to:']) {
    const { sent, fetcher } = recorder();
    const limiter = { limit: async ({ key }) => ({ success: !key.startsWith(blocked) }) };
    assert.equal((await sendConfirmation(post(inquiry), { ...env, CONFIRMATION_LIMIT: limiter }, fetcher)).status, 429);
    assert.equal(sent.length, 0);
  }
});

test('reports a failed send', async () => {
  const log = console.error;
  console.error = () => {};
  try {
    assert.equal((await sendConfirmation(post(inquiry), env, recorder(500).fetcher)).status, 502);
  } finally {
    console.error = log;
  }
});

test('the site worker routes to it', async () => {
  assert.equal((await worker.fetch(post(inquiry), {})).status, 503);
});

test('knows every service on the contact form', () => {
  const page = readFileSync(new URL('../../start-a-project.html', import.meta.url), 'utf8');
  const select = page.match(/<select id="service"[\s\S]*?<\/select>/)[0];
  for (const [, value] of select.matchAll(/<option value="([^"]+)"/g)) {
    if (value !== 'not-sure') assert.match(confirmationText('', value), /message about /, value);
  }
});
