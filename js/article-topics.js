/* A shareable, query-string topic filter. The full article list remains visible without JS. */
(() => {
  const filter = document.querySelector('.article-filter');
  if (!filter) return;
  const links = [...filter.querySelectorAll('[data-topic-filter]')];
  const valid = new Set(links.map(link => link.dataset.topicFilter));
  const requested = new URLSearchParams(location.search).get('tag') || '';
  const topic = valid.has(requested) ? requested : '';
  const groups = [...document.querySelectorAll('.art-group')];
  let count = 0;
  groups.forEach(group => {
    const cards = [...group.querySelectorAll('.art-card')];
    let visible = 0;
    cards.forEach(card => {
      const tags = (card.dataset.articleTags || '').split(/\s+/);
      card.hidden = Boolean(topic) && !tags.includes(topic);
      if (!card.hidden) { visible++; count++; }
    });
    group.hidden = visible === 0;
  });
  links.forEach(link => {
    if (link.dataset.topicFilter === topic) link.setAttribute('aria-current', 'page');
    else link.removeAttribute('aria-current');
  });
  const status = document.getElementById('article-filter-status');
  if (status && topic) {
    const label = links.find(link => link.dataset.topicFilter === topic).textContent.trim();
    status.textContent = count ? count + (count === 1 ? ' article' : ' articles') + ' about ' + label : 'No articles match this topic yet.';
    status.hidden = false;
  }
})();
