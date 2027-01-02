(function () {
  'use strict';
  var F=window.GM_FUNNEL;if(!F||!F.corePricing)return;
  var C=F.corePricing;
  function esc(s){return String(s).replace(/[&<>"']/g,function(c){return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c];});}
  function link(id,aud,opts){var p=F.getPlan(id);if(!p)return '/start-a-project';var q=new URLSearchParams({goal:p.goal,plan:p.id,step:'customize'});if(aud)q.set('audience',aud);if(opts)q.set('opts',opts);return '/start-a-project?'+q.toString()+'#build-my-plan';}
  var tabs=Array.from(document.querySelectorAll('.gm-pricing [data-group]'));
  function show(i){var a=C.audiences[i];if(!a)return;tabs.forEach(function(t,k){t.setAttribute('aria-selected',String(k===i));t.tabIndex=k===i?0:-1;});document.getElementById('category').textContent=a.label;
    var panel=document.getElementById('plans');panel.setAttribute('aria-labelledby','tab'+i);
    panel.innerHTML=a.plans.map(function(id,j){var p=C.packages.find(function(x){return x[0]===id;});var name=['Starter','Standard','Complete'][j];return '<article class="card'+(j===1?' featured':'')+'">'+(j===1?'<span class="flag">Most popular</span>':'')+'<p class="plan">'+name+'</p><p class="name">'+esc(p[3])+'</p><div class="price"><strong>$'+p[4]+'</strong><small>one time</small></div><div class="credit"><strong>'+p[5]+' work credits</strong><span class="dots" aria-hidden="true">'+Array.from({length:10},function(_,k){return '<i class="dot'+(k<p[5]?' on':'')+'"></i>';}).join('')+'</span></div><p class="desc">'+esc(p[6])+'</p><ul class="features">'+p[7].map(function(t){return '<li><span class="check">✓</span>'+esc(t)+'</li>';}).join('')+'</ul><a class="choose" href="'+esc(link(id,a.id))+'">Choose '+name+'</a></article>';}).join('');
    var m=C.memberships.find(function(x){return x[0]===a.membership;});document.getElementById('monthprice').textContent='$'+m[2];document.getElementById('monthcredits').textContent=m[3]+' work credits monthly';document.getElementById('memberlink').href=link(m[0],a.id);
  }
  if(tabs.length){tabs.forEach(function(t,i){t.addEventListener('click',function(){show(i);});t.addEventListener('keydown',function(e){var n=e.key==='ArrowRight'?(i+1)%tabs.length:e.key==='ArrowLeft'?(i+tabs.length-1)%tabs.length:e.key==='Home'?0:e.key==='End'?tabs.length-1:-1;if(n>=0){e.preventDefault();show(n);tabs[n].focus();}});});show(0);}
  var audience=document.getElementById('audience'),service=document.querySelector('.gm-core #service'),goal=document.querySelector('.gm-core #goal');
  if(!service||!goal||!audience)return;
  var goals=[
    [['Launch a one-page site','solo-standard','online-presence'],['Add booking and payment to my existing site','solo-starter'],['Fix a small website issue','work-ticket']],
    [['Get AI setup and training','ai-consulting'],['Build a simple quote calculator','simple-feature'],['Pilot private AI with non-sensitive records','custom-app','custom-app','app-assistant']],
    [['Automate a repeated task','workflow-time-saver'],['Organize documents and approvals','process-system'],['Review my technology','business-checkup'],['Reduce software costs','cost-cleanup'],['Find business opportunities','opportunity-list'],['Set up remote work','work-anywhere'],['Get ongoing help','technology-partner','partner-business']],
    [['Set up backups','backup-setup'],['Protect accounts and devices','security-setup'],['Fix a small PC problem','pc-quick-fix'],['Improve computer performance','pc-performance-protection']]
  ];
  // Only expose valid published packages.
  goals=goals.map(function(rows){return rows.filter(function(r){return !!F.getPlan(r[1]);});});
  function update(rebuild){var i=Number(service.value),a=C.audiences[audience.selectedIndex]||C.audiences[0];if(rebuild){goal.innerHTML=goals[i].map(function(g,k){return '<option value="'+k+'">'+esc(g[0])+'</option>';}).join('');}var g=goals[i][Number(goal.value)||0];if(!g)return;var id=(a.id!=='solo'&&g[2])||g[1];if(g[1]==='technology-partner'&&a.id==='organization')id='partner-organization';var p=F.getPlan(id);document.getElementById('total').textContent=p.price.display;document.getElementById('summary').textContent=p.result;document.getElementById('continue').href=link(id,a.id,g[3]);document.querySelectorAll('.gm-core [data-card]').forEach(function(c){c.classList.toggle('selected',Number(c.dataset.card)===i);});}
  service.addEventListener('change',function(){update(true);});audience.addEventListener('change',function(){update(false);});goal.addEventListener('change',function(){update(false);});
  document.querySelectorAll('.gm-core .choose-core').forEach(function(a){a.addEventListener('click',function(e){e.preventDefault();service.value=a.dataset.op;update(true);document.getElementById('builder').scrollIntoView({block:'start',behavior:window.matchMedia('(prefers-reduced-motion: reduce)').matches?'auto':'smooth'});service.focus({preventScroll:true});});});
  update(true);
}());
