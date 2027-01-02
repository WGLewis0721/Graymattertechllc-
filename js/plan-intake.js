/* =============================================================
   GRAY MATTER — PLAN INTAKE (send form on start-a-project.html)
   =============================================================
   Listens for the plan built in js/funnel.js on the same page and
   turns it into something a human can read and the inquiry email
   can carry:

     * a plain-language "Your Plan" panel beside the form
     * structured hidden fields: goal, starting point, options,
       answers, displayed price, displayed timeline, next step

   Changing the plan updates both. Nothing the visitor typed or
   picked by hand is ever overwritten. The FormSubmit action,
   validation, and success/error behaviour live in js/main.js.
   ============================================================= */
(function () {
  'use strict';

  const form = document.getElementById('contact-form');
  const mount = document.querySelector('[data-plan-intake]');
  if (!form || !mount || !window.GM_FUNNEL) return;

  const F = window.GM_FUNNEL;
  const description = form.querySelector('#description');
  const service = form.querySelector('#service');
  const success = form.querySelector('#success');
  let autoSuccess = '';
  let autoText = '';
  // A service named in the link was preselected by js/main.js, not by hand.
  const linkedService = service ? service.value : '';
  let autoService = linkedService;

  function esc(value) {
    return String(value == null ? '' : value).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function set(name, value) {
    const field = form.querySelector('[name="' + name + '"]');
    if (field) field.value = value;
  }

  function fillDescription(text) {
    if (!description || (description.value && description.value !== autoText)) return;
    description.value = text;
    autoText = text;
  }

  function fillService(value) {
    if (!service || (service.value && service.value !== autoService)) return;
    if (value && !service.querySelector('option[value="' + value + '"]')) return;
    service.value = value;
    autoService = value;
  }

  function fillOutcome(text) {
    if (!success || (success.value && success.value !== autoSuccess)) return;
    success.value = text;
    autoSuccess = text;
  }

  function clear(outcome) {
    mount.hidden = true;
    mount.innerHTML = '';
    ['plan_starting_point', 'plan_options', 'plan_answers', 'plan_price', 'plan_timeline', 'plan_next_step']
      .forEach(function (name) { set(name, ''); });
    set('plan_goal', outcome ? outcome.title : '');
    set('goal', outcome ? outcome.legacyGoal || outcome.id : '');
    fillDescription('');
    fillOutcome('');
    if (autoService) fillService(linkedService);
  }

  function show(current) {
    const plan = current && current.plan ? F.getPlan(current.plan) : null;
    if (!plan) { clear(current && current.goal ? F.getOutcome(current.goal) : null); return; }

    const optionIds = (current.options || []).filter(function (id) { return F.allows(plan.id, id); });
    const answers = current.answers || {};
    const quick = current.quick;
    const audience = {solo:'Individual / Solo entrepreneur',business:'Business',organization:'Organization'}[new URLSearchParams(window.location.search).get('audience')] || '';
    const outcome = F.getOutcome(plan.goal);
    const money = F.pricing(plan.id, optionIds);
    const action = F.resolveAction(plan.id);
    const optionLabels = optionIds.map(function (id) { return F.getOption(id).label; });
    const answerLines = F.questions.map(function (q) {
      const match = q.options.filter(function (o) { return o.id === answers[q.id]; })[0];
      return match ? q.label + ' ' + match.label : null;
    }).filter(Boolean);

    mount.innerHTML =
      '<div class="plan-intake">' +
        '<h3>' + esc(outcome ? outcome.planTitle : 'Your Plan') + '</h3>' +
        '<dl class="plan-intake-list">' +
          (audience ? '<div><dt>Customer type</dt><dd>' + esc(audience) + '</dd></div>' : '') +
          '<div><dt>Starting with</dt><dd>' + esc(plan.name) + '</dd></div>' +
          '<div><dt>Included</dt><dd>' + esc(money.includes.join(' · ')) + '</dd></div>' +
          (optionLabels.length
            ? '<div><dt>You added</dt><dd>' + esc(optionLabels.join(' · ')) + '</dd></div>' : '') +
          '<div><dt>Price</dt><dd>' + esc(money.price.display) + '</dd></div>' +
          '<div><dt>Timeline</dt><dd>' + esc(money.timeline.display) + '</dd></div>' +
        '</dl>' +
        (money.upgradeReason
          ? '<p class="plan-intake-upgrade"><i class="fa-solid fa-circle-info" aria-hidden="true"></i> ' +
            esc(money.upgradeReason) + '</p>'
          : '') +
        (plan.excludes && !optionLabels.length ? '<p class="plan-intake-note">' + esc(plan.excludes) + '</p>' : '') +
        (action.kind === 'checkout'
          ? '<p class="plan-intake-note"><a href="' + esc(action.href) + '" target="_blank" rel="noopener">' +
              esc(action.label) + '</a> ' + esc(action.note) + '</p>'
          : '') +
        '<p class="plan-intake-note">Work is carried out under the <a href="/agreement">client agreement</a>. ' +
          'Sending a plan is a request, not a signature.</p>' +
      '</div>';
    mount.hidden = false;

    set('goal', outcome ? outcome.legacyGoal || outcome.id : '');
    set('plan_goal', outcome ? outcome.title : '');
    set('plan_starting_point', plan.name + ' (' + plan.serviceName + ')');
    set('plan_options', optionLabels.length ? optionLabels.join('; ') : 'None');
    set('plan_answers', [audience, quick ? quick.sentence : '', ...answerLines].filter(Boolean).join(' | ') || 'Guided questions not used');
    set('plan_price', money.price.display +
      (money.price.status === 'approved' ? ' (published starting price)' : ' (not yet quoted)'));
    set('plan_timeline', money.timeline.display +
      (money.timeline.status === 'approved' ? ' (published typical delivery)' : ' (not yet quoted)'));
    set('plan_next_step', current.next === 'review'
      ? 'Review it with me before anything is booked'
      : 'Send my plan and confirm scope, price, and timeline');

    fillService(plan.service);
    fillOutcome(quick ? quick.outcome : '');
    fillDescription((quick ? quick.sentence + '\n\n' : '') + 'I’d like to start with ' + plan.name +
      (optionLabels.length ? ', plus ' + optionLabels.join(', ') : '') + '.\n\n');
  }

  document.addEventListener('gm:plan', function (event) { show(event.detail); });
  if (F.current && (F.current.plan || F.current.goal)) show(F.current);
})();
