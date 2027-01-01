// Sends the customer a short confirmation after the contact form is delivered.
// Stays off (503) until the RESEND_API_KEY secret exists on the Worker.
// The email never repeats free text from the form, so it cannot carry spam.

export const confirmationPath = '/api/inquiry-confirmation';

const productionOrigin = 'https://graymatterdigitalsolutions.com';
const from = 'William at Gray Matter <hello@graymatterdigitalsolutions.com>';
const replyTo = 'graymattertechllc@gmail.com';
const maxBody = 2000;

const services = new Map([
  ['business-technology-checkup', 'Business Technology Checkup'],
  ['pc-performance-protection', 'PC Performance Protection'],
  ['business-websites', 'Website Solutions'],
  ['ai-consulting', 'AI Consulting'],
  ['custom-apps-ai', 'Custom Apps & AI'],
  ['workflow-automation', 'Workflow Automation'],
  ['process-documentation', 'Process & Documentation Systems'],
  ['backup-recovery', 'Backup & Recovery'],
  ['business-security', 'Business Security'],
  ['work-from-anywhere', 'Work From Anywhere'],
  ['technology-cost-cleanup', 'Technology Cost Cleanup'],
  ['technology-partner', 'Technology Partner'],
  ['business-opportunity-finder', 'Business Opportunity Finder'],
  ['government', 'Government & Public Sector'],
  ['cloud-infrastructure', 'Cloud Infrastructure'],
  ['cloud-security', 'Cloud Security Consulting'],
  ['devops', 'DevOps & Automation'],
  ['technology-consulting', 'Technology Consulting'],
]);

const reply = status => new Response(null, { status, headers: { 'Cache-Control': 'no-store' } });

// Letters, spaces, hyphens and apostrophes only: no links or addresses.
function firstName(value) {
  const first = typeof value === 'string' ? value.trim().split(/\s+/)[0] : '';
  return /^[\p{L}\p{M}'’-]{1,30}$/u.test(first) ? first : '';
}

export function confirmationText(name, service) {
  const label = services.get(service);
  return [
    name ? `Hi ${name},` : 'Hi,',
    '',
    `Thanks for reaching out. I got your message${label ? ` about ${label}` : ''}, and I'll get back to you within 24 hours.`,
    '',
    'If something in it was wrong, or an assistant filled out the form for you and you want to change it, just reply to this email.',
    '',
    "If you didn't contact Gray Matter, you can ignore this. You won't be added to any list.",
    '',
    'William Lewis',
    'Gray Matter LLC, Montgomery, Alabama',
    '334-652-2601',
  ].join('\n');
}

export async function sendConfirmation(request, env, fetcher = fetch) {
  if (request.method !== 'POST') {
    return new Response(null, { status: 405, headers: { Allow: 'POST' } });
  }
  if (new URL(request.url).origin !== productionOrigin || request.headers.get('Origin') !== productionOrigin) {
    return reply(403);
  }
  if (!env.RESEND_API_KEY || !env.CONFIRMATION_LIMIT) return reply(503);
  if (!(request.headers.get('Content-Type') || '').startsWith('application/json')) return reply(415);

  let data;
  try {
    const body = await request.text();
    if (body.length > maxBody) return reply(413);
    data = JSON.parse(body);
  } catch {
    return reply(400);
  }

  const email = typeof data?.email === 'string' ? data.email.trim().toLowerCase() : '';
  if (email.length > 254 || !/^[^\s@,;<>"]+@[^\s@,;<>"]+\.[^\s@,;<>"]+$/.test(email)) return reply(400);

  const visitor = request.headers.get('CF-Connecting-IP') || 'unknown';
  for (const key of [`ip:${visitor}`, `to:${email}`]) {
    if (!(await env.CONFIRMATION_LIMIT.limit({ key })).success) return reply(429);
  }

  // One confirmation per address per day, even if the form is sent twice.
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(email));
  const id = [...new Uint8Array(digest)].map(byte => byte.toString(16).padStart(2, '0')).join('');

  try {
    const response = await fetcher('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${env.RESEND_API_KEY}`,
        'Content-Type': 'application/json',
        'Idempotency-Key': `inquiry-${new Date().toISOString().slice(0, 10)}-${id}`,
      },
      body: JSON.stringify({
        from,
        to: [email],
        reply_to: replyTo,
        subject: 'I got your message - Gray Matter',
        text: confirmationText(firstName(data.name), data.service),
      }),
    });
    // 409: this address already got today's confirmation with different details.
    if (response.ok || response.status === 409) return reply(204);
    console.error('Confirmation email failed:', response.status);
  } catch (error) {
    console.error('Confirmation email failed:', error?.name);
  }
  return reply(502);
}
