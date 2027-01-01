/* A plain-language bridge to the existing package builder. IDs only;
   actual package prices, included scope and options remain in GM_FUNNEL. */
(function (global) {
  'use strict';
  const F = global.GM_FUNNEL;
  if (!F) return;
  const businesses = [
    ['local-services', 'a personal, home or auto service business', ['booking','website','automation']],
    ['construction-trades', 'a construction or trades business', ['booking','automation','documents']],
    ['retail', 'a retail or e-commerce business', ['website','app','automation']],
    ['food-hospitality', 'a food or hospitality business', ['booking','website','app']],
    ['professional-services', 'a professional services firm', ['documents','private-ai','automation']],
    ['health-wellness', 'a healthcare or wellness practice', ['booking','documents','automation']],
    ['real-estate', 'a real estate or property business', ['website','automation','documents']],
    ['manufacturing-logistics', 'a manufacturing, wholesale or logistics business', ['app','documents','partner']],
    ['education', 'a school or education program', ['website','documents','app']],
    ['churches-nonprofits', 'a church or nonprofit', ['website','app','documents']],
    ['government', 'a government or public-sector organization', ['documents','security','partner']],
    ['other', 'another business or organization', ['website','automation','checkup']]
  ];
  // Old preview links remain usable without exposing overlapping categories.
  const legacyBusiness = {
    'barbers-salons':'local-services', 'detailers':'local-services',
    'cleaning-services':'local-services', 'appointment-businesses':'local-services',
    'contractors':'construction-trades', 'food-trucks':'food-hospitality',
    'entrepreneurs':'other', 'multi-location':'other'
  };
  // [ID, sentence fragment, existing starting point, compatible desired results].
  // Last field of each result is an optional, explicitly requested existing add-on.
  const services = [
    ['website','a website','online-presence',[
      ['found','more customers can find me','Get found'],['trust','customers know they can trust my business','Build trust'],['visibility','more people can find me on Google','Get found','web-google']]],
    ['booking','online booking and quotes','customer-actions',[
      ['book','customers can book without calling me','Get booked'],['quotes','customers can request a quote online','Get more quotes'],['payments','customers can book and pay online','Get paid','web-payments']]],
    ['automation','automated workflows','workflow-time-saver',[
      ['followups','I can follow up without remembering every customer','Save time','flow-followups'],['invoices','I spend less time chasing invoices','Get paid','flow-invoices'],['orders','I can keep orders organized','Stay organized']]],
    ['documents','organized paperwork and documents','process-system',[
      ['find','my team can find the right documents quickly','Find it faster'],['steps','everyone knows how to do the work','Stay organized','doc-checklists'],['train','new staff can get up to speed faster','Train faster','doc-training']]],
    ['private-ai','a private AI assistant','custom-app',[
      ['records','my team can search sensitive records privately','Keep records private','app-assistant'],['answers','staff can find answers in our own documents','Find answers','app-assistant']]],
    ['app','a custom business app','custom-app',[
      ['portal','customers and staff can track things in one place','Stay organized','app-portal'],['booking','customers can book or order on their own','Get booked','app-booking'],['payments','customers can pay or access their membership online','Get paid','app-payments']]],
    ['ai','help putting AI to work','ai-consulting',[
      ['routine','my team can spend less time on repetitive work','Save time'],['calls','I can explore ways to handle missed calls','Miss fewer calls','ai-receptionist']]],
    ['opportunities','a list of business opportunities','opportunity-list',[
      ['leads','I know which potential customers to contact','Find customers'],['contracts','I can find contracts worth pursuing','Find contracts','opp-contracts']]],
    ['remote','secure remote access','work-anywhere',[
      ['access','I can get work done away from the office','Work anywhere'],['team','my team can reach the tools they need','Connect my team','remote-team']]],
    ['cost','a technology cost review','cost-cleanup',[
      ['bills','I can find unnecessary software bills','Cut costs'],['spend','I know where my technology money goes','Spend wisely']]],
    ['security','better business security','security-setup',[
      ['accounts','I can reduce the risk of account problems','Protect accounts'],['devices','I can better protect business devices','Protect devices','prot-devices']]],
    ['backup','backups and recovery','backup-setup',[
      ['files','I can recover important files if something goes wrong','Protect files'],['tested','I know the recovery process has been tested','Test recovery','prot-restore-test']]],
    ['protection','security and backups together','complete-protection',[
      ['continuity','I can reduce the risk of losing access to business systems','Protect my business']]],
    ['performance','better computer performance','pc-performance-protection',[
      ['responsive','my team can spend less time waiting on slow computers','Keep working']]],
    ['checkup','a business technology checkup','business-checkup',[
      ['priorities','I know what to fix first and what can wait','Make a plan'],['investment','I know where to invest in technology','Spend wisely']]],
    ['partner','an ongoing technology partner','technology-partner',[
      ['support','I have someone to turn to when technology gets in the way','Get support'],['growth','I can grow without hiring a full-time technology team','Make room to grow']]]
  ];
  function resolve(businessId, serviceId, outcomeId) {
    const business = businesses.find(b => b[0] === businessId) || businesses.find(b => b[0] === legacyBusiness[businessId]);
    const service = services.find(s => s[0] === serviceId);
    const outcome = service && service[3].find(o => o[0] === outcomeId);
    const plan = service && F.getPlan(service[2]);
    if (!business || !service || !outcome || !plan || (outcome[3] && !F.allows(plan.id, outcome[3]))) return null;
    return {
      businessId: business[0], serviceId, outcomeId, business: business[1], service: service[1], outcome: outcome[1], hover: outcome[2],
      sentence: 'I run ' + business[1] + ' and I want ' + service[1] + ' so that ' + outcome[1] + '.',
      goal: plan.goal, plan: plan.id, options: outcome[3] ? [outcome[3]] : []
    };
  }
  function fromParams(params) {
    return resolve(params.get('quick_business'), params.get('quick_service'), params.get('quick_outcome'));
  }
  function writeParams(params, choice) {
    ['quick_business','quick_service','quick_outcome'].forEach(k => params.delete(k));
    if (choice) {
      params.set('quick_business', choice.businessId);
      params.set('quick_service', choice.serviceId);
      params.set('quick_outcome', choice.outcomeId);
    }
  }
  function link(choice) {
    const params = new URLSearchParams({goal: choice.goal, plan: choice.plan, step: 'customize'});
    if (choice.options.length) params.set('opts', choice.options.join(','));
    writeParams(params, choice);
    return '/start-a-project?' + params.toString() + '#build-my-plan';
  }
  global.GM_QUICK_PLAN = { businesses, services, resolve, fromParams, writeParams, link };
  const form = global.document && document.querySelector('[data-quick-plan]');
  if (!form) return;
  const business = form.querySelector('[name="quick_business"]');
  const service = form.querySelector('[name="quick_service"]');
  const outcome = form.querySelector('[name="quick_outcome"]');
  const button = form.querySelector('button');
  const normal = button.querySelector('[data-quick-default]');
  const hover = button.querySelector('[data-quick-hover]');
  const status = form.querySelector('[data-quick-status]');
  function selectOptions(control, placeholder, rows, group) {
    const empty = new Option(placeholder,'');
    empty.disabled = true;
    empty.selected = true;
    control.replaceChildren(empty);
    if (group) {
      const recommended = document.createElement('optgroup');
      recommended.label = 'Common starting points';
      group.forEach(id => {
        const row = rows.find(r => r[0] === id);
        if (row) recommended.append(new Option(row[1], row[0]));
      });
      const other = document.createElement('optgroup');
      other.label = 'Other services';
      rows.filter(r => !group.includes(r[0])).forEach(r => other.append(new Option(r[1],r[0])));
      control.append(recommended,other);
    } else rows.forEach(r => control.append(new Option(r[1],r[0])));
    control.disabled = !rows.length;
  }
  function update() {
    [business,service,outcome].forEach(control => {
      const field = control.closest('.quick-plan-field');
      field.querySelector('.quick-plan-value').textContent = control.selectedOptions[0]?.text || '';
      field.dataset.disabled = String(control.disabled);
    });
    const choice = resolve(business.value, service.value, outcome.value);
    button.disabled = !choice;
    hover.textContent = choice ? choice.hover + ' →' : 'Let’s work →';
    status.textContent = choice ? 'Your plan is ready to customize.' : '';
    return choice;
  }
  function selectBusiness() {
    const row = businesses.find(b => b[0] === business.value);
    selectOptions(service,'Choose a service…',row ? services : [],row && row[2]);
    selectOptions(outcome,'Choose your outcome…',[]);
    update();
  }
  function selectService() {
    const row = services.find(s => s[0] === service.value);
    selectOptions(outcome,'Choose your outcome…',row ? row[3] : []);
    update();
  }
  selectOptions(business,'Choose your industry…',businesses);
  selectBusiness();
  business.addEventListener('change',selectBusiness);
  service.addEventListener('change',selectService);
  outcome.addEventListener('change',update);
  form.addEventListener('submit',event => {
    event.preventDefault();
    const choice = update();
    if (!choice) return;
    button.dataset.loading = 'true';
    button.disabled = true;
    button.setAttribute('aria-busy','true');
    normal.textContent = 'Opening your plan…';
    global.location.assign(link(choice));
  });
  global.addEventListener('pageshow',() => {
    // Returning from the builder keeps the visitor's choices where possible.
    const b = business.value, s = service.value, o = outcome.value;
    if (b) { selectBusiness(); service.value = s; selectService(); outcome.value = o; }
    delete button.dataset.loading;
    button.removeAttribute('aria-busy');
    normal.textContent = 'Let’s work →';
    update();
  });
  const prior = fromParams(new URLSearchParams(global.location.search));
  if (prior) { business.value = prior.businessId; selectBusiness(); service.value = prior.serviceId; selectService(); outcome.value = prior.outcomeId; update(); }
  form.hidden = false;
})(window);
