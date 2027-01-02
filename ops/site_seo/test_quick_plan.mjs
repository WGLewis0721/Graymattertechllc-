import {test} from 'node:test';
import assert from 'node:assert/strict';
import vm from 'node:vm';
import {readFileSync} from 'node:fs';
const root = new URL('../../', import.meta.url);
const window = {};
const env = vm.createContext({window,URLSearchParams});
for (const file of ['js/funnel-data.js','js/quick-plan.js']) {
  vm.runInContext(readFileSync(new URL(file,root),'utf8'), env);
}
const Q=window.GM_QUICK_PLAN,F=window.GM_FUNNEL;
test('every business, service and outcome maps to a real package and compatible scope',()=>{
  let total=0;
  for(const b of Q.businesses)for(const s of Q.services)for(const o of s[3]) {
    const q=Q.resolve(b[0],s[0],o[0]);
    assert.ok(q, [b[0],s[0],o[0]].join('/'));
    assert.equal(F.getPlan(q.plan).goal,q.goal);
    assert.ok(q.options.every(id=>F.allows(q.plan,id)));
    const price=F.pricing(q.plan,q.options).price.display;
    for(const match of price.matchAll(/\$([\d,]+)/g)) assert.ok(Number(match[1].replaceAll(',',''))<=500,price);
    const route=new URL(Q.link(q),'https://example.test');
    assert.equal(route.pathname,'/start-a-project');
    assert.equal(route.hash,'#build-my-plan');
    assert.equal(route.searchParams.get('step'),'customize');
    assert.equal(route.searchParams.get('plan'),q.plan);
    assert.equal(Q.fromParams(route.searchParams).sentence,q.sentence);
    total++;
  }
  assert.ok(total>=400);
});
test('booking and payments are included in the standard commercial website',()=>{
  const q=Q.resolve('local-services','booking','payments');
  assert.equal(q.sentence,'I run a personal, home or auto service business and I want online booking and quotes so that customers can book and pay online.');
  assert.equal(F.pricing(q.plan,q.options).price.display,'$199 · 5 work credits');
  assert.equal(F.pricing(Q.resolve('local-services','booking','book').plan,[]).price.display,'$199 · 5 work credits');
});
test('private AI is scoped as an assistant fit check, not an unapproved fixed price',()=>{
  const q=Q.resolve('professional-services','private-ai','records');
  assert.equal(q.plan,'custom-app');
  assert.ok(q.options.includes('app-assistant'));
  assert.equal(F.pricing(q.plan,q.options).price.status,'fit-check');
  assert.equal(F.pricing(q.plan,q.options).price.display,'$500 · 10 work credits (Project)');
});
test('reject unknown and incompatible values from URLs',()=>{
  assert.equal(Q.resolve('bad','booking','book'),null);
  assert.equal(Q.resolve('local-services','backup','payments'),null);
  assert.equal(Q.fromParams(new URLSearchParams('quick_business=detailers&quick_service=booking&quick_outcome=%3Cscript%3E')),null);
  const p=new URLSearchParams('quick_business=bad&quick_service=backup&quick_outcome=invalid');
  Q.writeParams(p,null);
  assert.equal(p.toString(),'');
});

test('old preview choices map into the broader category, and the fallback reads naturally',()=>{
  assert.equal(Q.resolve('detailers','booking','book').businessId,'local-services');
  assert.match(Q.resolve('other','website','found').sentence,/^I run another business or organization and I want/);
  assert.equal(new Set(Q.businesses.map(x=>x[1])).size,Q.businesses.length);
});


test('homepage HTML mirrors the current industry choices and sitemap uses canonical routes',()=>{
  const page=readFileSync(new URL('index.html',root),'utf8');
  const select=page.match(/<select name="quick_business"[^>]*>([\s\S]*?)<\/select>/)[1];
  const choices=[...select.matchAll(/<option value="([^"]+)">([^<]+)<\/option>/g)].map(x=>[x[1],x[2]]);
  assert.equal(JSON.stringify(choices),JSON.stringify(Q.businesses.map(x=>[x[0],x[1]])));
  const sitemap=readFileSync(new URL('sitemap.xml',root),'utf8');
  assert.match(sitemap,/<loc>https:\/\/graymatterdigitalsolutions\.com\/start-a-project<\/loc>/);
  assert.ok(![...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].some(x=>x[1].includes('?')));
  const robots=readFileSync(new URL('robots.txt',root),'utf8');
  assert.match(robots,/User-agent: OAI-SearchBot\s+Allow: \//);
  assert.match(robots,/Sitemap: https:\/\/graymatterdigitalsolutions\.com\/sitemap\.xml/);
});

test('published packages and legacy links use the canonical pricing catalog',()=>{
  const expected = {
    'solo-starter':[99,4],'solo-standard':[199,5],'solo-complete':[299,6],
    'online-presence':[199,5],'customer-actions':[349,7],'business-complete':[499,10],
    'organization-starter':[299,6],'organization-standard':[399,8],'organization-complete':[499,10],
    'technology-partner':[99,2],'partner-business':[229,5],'partner-organization':[449,10],
    'work-ticket':[50,1],'work-spike':[100,2],'work-story':[100,2],
    'work-feature':[200,4],'work-epic':[350,7],'work-project':[500,10]
  };
  for(const [id,[amount,credits]] of Object.entries(expected)){
    const plan=F.getPlan(id);
    assert.equal(plan.amount,amount,id); assert.equal(plan.credits,credits,id);
    assert.equal(F.resolveAction(id).kind,'inquiry',id);
  }
  for (const id of ['online-presence','customer-actions','business-complete','solo-standard','solo-complete']){
    assert.ok(!F.allows(id,'web-booking')); assert.ok(!F.allows(id,'web-payments'));
  }
  const faq=readFileSync(new URL('services/business-websites.html',root),'utf8');
  assert.equal([...faq.matchAll(/Every commercial website package includes one compatible hosted booking flow and one hosted payment or deposit link when relevant/g)].length,2);
  assert.ok(!faq.includes('Business Complete adds one hosted payment link'));
});
