// ==UserScript==
// @name         Kyle's Doom Watchlist
// @namespace    kyle-doom-watchlist
// @version      1.5.5
// @description  39-entry Doom watchlist with movies and TV
// @match        https://yesmovies.ag/*
// @match        https://ww2.yesmovies.ag/*
// @match        https://www2.yesmovies.ag/*
// @match        https://*.yesmovies.ag/*
// @match        https://hydraflix.cc/*
// @match        https://www.hydraflix.cc/*
// @match        https://primevideo.com/*
// @match        https://www.primevideo.com/*
// @match        https://www.amazon.com/gp/video/*
// @match        https://www.amazon.com/s*
// @grant        GM_getValue
// @grant        GM_setValue
// @grant        GM_getTab
// @grant        GM_saveTab
// @grant        GM_registerMenuCommand
// @run-at       document-idle
// @noframes
// @homepageURL  https://github.com/kmorton23/Tech_Portfolio/tree/master/Doom-Watchlist
// @updateURL    https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js
// @downloadURL  https://raw.githubusercontent.com/kmorton23/Tech_Portfolio/master/Doom-Watchlist/dist/doom-watchlist.user.js
// ==/UserScript==

(() => {
  'use strict';

  const yesSite = location.hostname === 'yesmovies.ag' || location.hostname.endsWith('.yesmovies.ag');
  const hydra = ['hydraflix.cc','www.hydraflix.cc'].includes(location.hostname);
  const hydraSearchPage = hydra && /^\/search\/?$/i.test(location.pathname);
  const hydraSearch = title => {
    const u = new URL('https://www.hydraflix.cc/search/');
    u.searchParams.set('s',title);
    return u.href;
  };
  const hydraQueryMatches = i => hydraSearchPage && movies[i] &&
    norm(new URLSearchParams(location.search).get('s')) === norm(movies[i][1]);
  const amazon = location.hostname === 'www.amazon.com';
  const dedicatedPrime = ['primevideo.com','www.primevideo.com'].includes(location.hostname);
  const primeSearchPage = dedicatedPrime ? /^\/search(?:\/|$)/i.test(location.pathname) :
    amazon && location.pathname === '/s' && new URLSearchParams(location.search).get('i') === 'instant-video';
  const atPrime = dedicatedPrime || (amazon && (primeSearchPage || /^\/gp\/video\//i.test(location.pathname)));
  if ((amazon && !atPrime) || (dedicatedPrime && /\/(?:ap|account|signin|checkout|payment)(?:\/|$)/i.test(location.pathname))) return;

  // Viewing order is array position; IDs are stable storage keys, never renumber them.
  // TV entries and special editions are matched manually.
  const movies = [
    [1,'X-Men',2000], [2,'X2: X-Men United',2003,['X2','X-Men 2']],
    [3,'X-Men: The Last Stand',2006], [4,'X-Men: First Class',2011],
    [5,'X-Men: Days of Future Past',2014],
    [6,'Fantastic Four',2005], [7,'Fantastic Four: Rise of the Silver Surfer',2007],
    [8,'Fantastic Four',2015],
    [36,'Iron Man',2008], [37,'Iron Man 2',2010], [38,'Iron Man 3',2013],
    [39,'All Hail the King',2014,['Marvel One-Shot: All Hail the King'],true],
    [9,'Black Panther',2018],
    [35,'Thor: The Dark World',2013], [10,'Thor: Ragnarok',2017],
    [11,'Avengers: Infinity War',2018], [12,'Ant-Man and the Wasp',2018],
    [13,'Avengers: Endgame',2019], [14,'Endgame Encore',0,[],true],
    [15,'Loki — Season 1',0,[],true,1],
    [16,'Loki — Season 2',0,[],true,2],
    [17,'WandaVision',0,[],true,1],
    [18,'Doctor Strange in the Multiverse of Madness',2022],
    [19,'Agatha All Along',0,[],true,1],
    [20,'VisionQuest',0,[],true,1],
    [21,'The Falcon and the Winter Soldier',0,[],true,1],
    [22,'Shang-Chi and the Legend of the Ten Rings',2021],
    [23,'Spider-Man: No Way Home',2021],
    [24,'Spider-Man: Brand New Day (credits/bonus edition)',0,[],true],
    [25,'Thor: Love and Thunder',2022], [26,'Black Panther: Wakanda Forever',2022],
    [27,'Ant-Man and the Wasp: Quantumania',2023], [28,'The Marvels',2023],
    [29,'Deadpool & Wolverine',2024], [30,'Captain America: Brave New World',2025],
    [31,'Black Widow',2021], [32,'Thunderbolts',2025],
    [33,'The Fantastic Four: First Steps',2025,['Fantastic Four: First Steps']],
    [34,'Avengers: Doomsday']
  ];
  const key = 'kyle-doom-watchlist-v1';
  const seed = {
    1: {url:'https://ww2.yesmovies.ag/movie/x-men-1982.html',watched:false},
    3: {url:'https://ww2.yesmovies.ag/movie/x-men-the-last-stand-1984.html',watched:false}
  };
  // Draw the panel immediately. A delayed or unavailable tab API must not hide it.
  const tabKey = 'kyle-doom-active-title';
  const legacyIds = [1,2,3,4,5,6,7,8,9,10,11,12,13,14,18,22,23,24,25,26,27,28,29,30,31,32,33,34];
  const indexForId = id => movies.findIndex(m => m[0] === id);
  const tab = {};
  let gmTab = null, tabTouched = false;
  try {
    const cached = sessionStorage.getItem(tabKey);
    if (cached !== null) tab.doomSlot = indexForId(Number(cached));
    else {
      const legacy = sessionStorage.getItem('kyle-doom-active-slot');
      if (legacy !== null) tab.doomSlot = indexForId(legacyIds[Number(legacy)]);
    }
  } catch {}
  let reveal = () => alert('Doom List is loaded, but its panel did not initialize.');
  GM_registerMenuCommand('Open Doom List', () => reveal());
  const hostID = 'kyle-doom-watchlist-instance';
  if (document.getElementById(hostID)) return;

  const hydraSeed = {
    4:'https://www.hydraflix.cc/watch/movie/49538/x-men-first-class/',
    7:'https://www.hydraflix.cc/watch/movie/1979/fantastic-four-rise-of-the-silver-surfer/'
  };
  const primeSeed = {
    4:'https://www.primevideo.com/detail/0KEKSU74EC3LD40V9AX1GKQVBP',
    7:'https://www.primevideo.com/detail/0G54I66I4GY6DZR7HUU32V9H2X'
  };
  const state = () => {
    const saved = GM_getValue(key,{}) || {};
    const all = {...saved};
    for (const [id,entry] of Object.entries(seed)) all[id] = {...entry,...all[id]};
    for (const [id,hydraUrl] of Object.entries(hydraSeed)) all[id] = {hydraUrl,...all[id]};
    for (const [id,primeUrl] of Object.entries(primeSeed)) all[id] = {primeUrl,...all[id]};
    return all;
  };
  let refreshLinkColors = () => {};
  const save = (id, patch) => {
    const all = state();
    GM_setValue(key, {...all,[id]:{url:'',watched:false,...all[id],...patch}});
    refreshLinkColors();
  };
  const setSlot = value => {
    tabTouched = true;
    tab.doomSlot = value;
    const id = movies[value]?.[0] ?? -1;
    try { sessionStorage.setItem(tabKey,String(id)); } catch {}
    if (gmTab) {
      try { gmTab.doomTitleId = id; GM_saveTab(gmTab); } catch {}
    }
  };
  const slot = () => Number.isInteger(tab.doomSlot) && tab.doomSlot >= 0 &&
    tab.doomSlot < movies.length ? tab.doomSlot : -1;
  const norm = s => String(s || '').normalize('NFKD').toLowerCase()
    .replace(/&/g,' and ').replace(/[^a-z0-9]+/g,' ').trim();
  const siteURL = (raw, base = location.href) => {
    if (!raw) return null;
    try {
      const u = new URL(raw,base);
      if (u.protocol === 'https:' && !u.username && !u.password && !u.port &&
          (u.hostname === 'yesmovies.ag' || u.hostname.endsWith('.yesmovies.ag'))) {
        u.hash = '';
        return u;
      }
    } catch {}
    return null;
  };
  const movieURL = (raw, base) => {
    const u = siteURL(raw,base);
    return u && /^\/(?:movie|film|watch-movie)\/[^/]+\/?$/i.test(u.pathname) ? u : null;
  };
  const primeURL = (raw,base=location.href) => {
    if (!raw) return null;
    try {
      const u = new URL(raw,base);
      if (u.protocol !== 'https:' || u.username || u.password || u.port) return null;
      const onPV = ['primevideo.com','www.primevideo.com'].includes(u.hostname);
      const onAMZ = u.hostname === 'www.amazon.com';
      const id = (onPV ? u.pathname.match(/\/detail\/([A-Z0-9]{10,35})(?:\/|$)/i) :
        onAMZ ? u.pathname.match(/^\/gp\/video\/detail\/([A-Z0-9]{10,35})(?:\/|$)/i) : null)?.[1];
      if (!id) return null;
      return {id:id.toUpperCase(),href:'https://www.primevideo.com/detail/'+id.toUpperCase()};
    } catch { return null; }
  };
  const hydraURL = (raw,base=location.href) => {
    if (!raw) return null;
    try {
      const u = new URL(raw,base);
      if (u.protocol !== 'https:' || u.username || u.password || u.port ||
          !['hydraflix.cc','www.hydraflix.cc'].includes(u.hostname)) return null;
      const m = u.pathname.match(/^\/watch\/movie\/(\d+)\/[a-z0-9-]+\/?$/i);
      return m ? {hydraId:m[1],href:u.origin+u.pathname} : null;
    } catch { return null; }
  };
  const entry = i => state()[movies[i]?.[0]] || {};
  const isSeries = i => Boolean(movies[i]?.[5]);
  const tvLink = (raw, i) => {
    if (!raw || !isSeries(i)) return null;
    const yes = siteURL(raw);
    if (yes && /^\/(?:tv|tv-show|series|show|watch-series|watch-tv|episode|film)\/[^/]+(?:\/[^/]+)*\/?$/i.test(yes.pathname)) {
      return {provider:'yes',href:yes.href};
    }
    const prime = primeURL(raw);
    if (prime) return {provider:'prime',href:prime.href};
    try {
      const u = new URL(raw,location.href);
      const m = u.pathname.match(/^\/watch\/tv\/(\d+)\/(\d+)\/\d+\/[a-z0-9-]+\/?$/i);
      if (m && Number(m[2]) === movies[i][5] && u.protocol === 'https:' &&
          !u.username && !u.password && !u.port && ['hydraflix.cc','www.hydraflix.cc'].includes(u.hostname)) {
        return {provider:'hydra',href:u.origin+u.pathname};
      }
    } catch {}
    return null;
  };
  const seriesLinks = (e,i) => [e?.url,e?.hydraUrl,e?.primeUrl].map(raw=>tvLink(raw,i)).filter(Boolean);
  const providerLink = e => movieURL(e?.url) || hydraURL(e?.hydraUrl) || hydraURL(e?.url) ||
    primeURL(e?.primeUrl) || primeURL(e?.url);
  const expectedAt = i => providerLink(entry(i));
  const onMovie = i => {
    const e = entry(i), here = primeURL(location.href);
    if (hydra) {
      const on = hydraURL(location.href), wanted = hydraURL(e.hydraUrl) || hydraURL(e.url);
      return !!on && !!wanted && on.hydraId === wanted.hydraId;
    }
    if (atPrime) return !!here && here.id === (primeURL(e.primeUrl)||primeURL(e.url))?.id;
    const u = movieURL(e.url);
    return !!u && location.pathname.replace(/\/$/,'') === u.pathname.replace(/\/$/,'');
  };
  const packId = 'doom-watchlist-links';
  const maxPackBytes = 128 * 1024;
  const linkFields = ['url','hydraUrl','primeUrl'];
  const providerField = {yes:'url',hydra:'hydraUrl',prime:'primeUrl'};
  const plainRecord = value => value !== null && typeof value === 'object' && !Array.isArray(value);
  function packLink(raw,i) {
    if (typeof raw !== 'string' || raw.length > 768 || !/^https:\/\//i.test(raw)) return null;
    try {
      const u = new URL(raw);
      if (u.protocol !== 'https:' || u.username || u.password || u.port) return null;
      u.search = '';
      u.hash = '';
      if (!/^\/[A-Za-z0-9._~%\/-]+$/.test(u.pathname)) return null;
      const href = u.href;
      if (isSeries(i)) {
        const link = tvLink(href,i);
        return link ? {field:providerField[link.provider],href:link.href} : null;
      }
      const yes = movieURL(href), hydra = hydraURL(href), prime = primeURL(href);
      return yes ? {field:'url',href:yes.href} :
        hydra ? {field:'hydraUrl',href:hydra.href} :
        prime ? {field:'primeUrl',href:prime.href} : null;
    } catch { return null; }
  }
  function linksFor(e,i) {
    const links = {};
    // Prefer a provider's dedicated saved field over legacy links stored in url.
    for (const field of ['hydraUrl','primeUrl','url']) {
      const link = packLink(e?.[field],i);
      if (link && !links[link.field]) links[link.field] = link.href;
    }
    return links;
  }
  function makeLinkPack() {
    const all = state();
    const titles = {};
    movies.forEach(([id],i) => {
      const links = linksFor(all[id],i);
      if (Object.keys(links).length) titles[id] = links;
    });
    return {format:packId,version:1,titles};
  }
  function importLinkPack(json) {
    if (new TextEncoder().encode(json).length > maxPackBytes) throw Error('Link pack is too large.');
    let bundle;
    try { bundle = JSON.parse(json); } catch { throw Error('This file is not valid JSON.'); }
    if (!plainRecord(bundle) || bundle.format !== packId || bundle.version !== 1 || !plainRecord(bundle.titles)) {
      throw Error('This is not a supported Doom Watchlist link pack.');
    }
    const incoming = Object.entries(bundle.titles);
    if (incoming.length > movies.length) throw Error('Too many titles in the link pack.');
    const checked = [];
    for (const [id,links] of incoming) {
      const i = /^\d{1,2}$/.test(id) ? indexForId(Number(id)) : -1;
      if (i < 0 || String(movies[i][0]) !== id || !plainRecord(links)) throw Error('Invalid title in the link pack.');
      for (const [field,raw] of Object.entries(links)) {
        const link = packLink(raw,i);
        if (!linkFields.includes(field) || !link || link.field !== field) throw Error('Invalid link for title #'+id+'. No changes made.');
        checked.push({id,i,field,href:link.href});
      }
    }
    const effective = state();
    const saved = {...(GM_getValue(key,{}) || {})};
    let added = 0, kept = 0;
    for (const {id,i,field,href} of checked) {
      if (linksFor(effective[id],i)[field]) { kept++; continue; }
      const current = {...saved[id]};
      if (field === 'url') {
        const legacy = packLink(current.url,i);
        if (legacy && legacy.field !== 'url' && !current[legacy.field]) {
          current[legacy.field] = current.url;
        }
      }
      saved[id] = {...current,[field]:href};
      added++;
    }
    if (added) {
      GM_setValue(key,saved);
      refreshLinkColors();
    }
    return {added,kept};
  }
  function downloadLinkPack() {
    try {
      const pack = makeLinkPack();
      const file = new Blob([JSON.stringify(pack,null,2)+'\n'],{type:'application/json'});
      const href = URL.createObjectURL(file);
      const link = document.createElement('a');
      link.href = href;
      link.download = 'doom-watchlist-links.json';
      ui.append(link);
      try { link.click(); } finally {
        link.remove();
        setTimeout(() => URL.revokeObjectURL(href),1000);
      }
      say('Exported links for '+Object.keys(pack.titles).length+' titles. Nothing was uploaded.');
    } catch { say('Could not export links on this page. Check your browser download settings.'); }
  }

  function primeSearch(title, year) {
    const url = new URL('https://www.primevideo.com/search');
    url.searchParams.set('phrase', title+(year ? ' '+year : ''));
    return url.href;
  }

  const host = document.createElement('aside');
  host.id = hostID;
  host.setAttribute('popover','manual');
  const ui = host.attachShadow({mode:'open'});
  const css = document.createElement('style');
  css.textContent = ':host{all:initial;position:fixed!important;inset:auto 14px 14px auto!important;margin:0!important;padding:0!important;border:0!important;background:transparent!important;display:block!important;z-index:2147483647;color:#fff;font:14px system-ui}details{background:#152820;padding:10px;border:1px solid #75c997;border-radius:9px;width:min(340px,85vw)}summary,button{cursor:pointer}button,select{font:inherit;margin:3px;padding:6px;background:#234637;color:white;border:1px solid #75c997;border-radius:5px}select{max-width:100%}p{margin:8px 3px;overflow-wrap:anywhere} details.watch-picker{box-sizing:border-box;width:100%;margin:8px 0;padding:7px;max-width:100%}.movie-rows{display:grid;gap:3px;margin-top:6px;max-height:min(44vh,360px);overflow:auto;overscroll-behavior:contain}.movie-rows button{display:block;width:100%;margin:0;text-align:left;overflow-wrap:anywhere;background:#18342a;border-color:#436558}.movie-rows button[aria-pressed=true]{border-color:#fff}.movie-rows button:focus-visible,summary:focus-visible{outline:2px solid #fff;outline-offset:-2px}.linked,.movie-rows button.linked{color:#99f2b2}.missing,.movie-rows button.missing{color:#ffabab}';
  ui.append(css);
  const add = (tag, parent, content) => {
    const e = document.createElement(tag);
    if (content !== undefined) e.textContent = content;
    parent.append(e);
    return e;
  };
  const panel = add('details',ui);
  panel.open = true;
  add('summary',panel,'Doom List • YesMovies / HydraFlix / Prime');
  // HTML buttons keep the row colors visible even when Chrome uses a native menu for selects.
  const watchPicker = add('details',panel);
  watchPicker.className = 'watch-picker';
  const selection = add('summary',watchPicker);
  const rows = add('div',watchPicker);
  rows.className = 'movie-rows';
  let selectedIndex = 0;
  const labelFor = ([,title,year,, ,season],i) => (i+1)+'. '+title+(year ? ' ('+year+')' : '')+(season ? ' [TV]' : '');
  const picker = {
    get value() { return String(selectedIndex); },
    set value(raw) {
      const i = Number(raw);
      if (!Number.isInteger(i) || !movies[i]) return;
      selectedIndex = i;
      refreshLinkColors();
    }
  };
  const movieButtons = movies.map((movie,i) => {
    const button = add('button',rows,labelFor(movie,i));
    button.type = 'button';
    button.addEventListener('click', () => {
      picker.value = i;
      watchPicker.open = false;
      selection.focus();
    });
    return button;
  });
  refreshLinkColors = () => {
    const all = state();
    movies.forEach((movie,i) => {
      const linked = isSeries(i) ? seriesLinks(all[movie[0]],i).length > 0 : Boolean(providerLink(all[movie[0]]));
      const button = movieButtons[i];
      const label = labelFor(movie,i)+(linked ? ' · Linked' : ' · No link');
      button.textContent = label;
      button.className = linked ? 'linked' : 'missing';
      button.setAttribute('aria-pressed',String(i === selectedIndex));
      if (i === selectedIndex) {
        selection.textContent = label;
        selection.className = button.className;
      }
    });
  };
  watchPicker.addEventListener('toggle', () => {
    if (watchPicker.open) refreshLinkColors();
  });
  panel.addEventListener('toggle', () => {
    if (panel.open) refreshLinkColors();
  });
  const initialState = state();
  picker.value = slot() >= 0 ? slot() : Math.max(0,movies.findIndex(([id])=>!initialState[id]?.watched));
  const status = add('p',panel,'Start here or scan the visible catalog for more matches.');
  status.setAttribute('role','status');
  const say = msg => { status.textContent = msg; };
  const controls = add('div',panel);
  const btn = (label,fn) => {
    const b = add('button',controls,label);
    b.type = 'button';
    b.addEventListener('click',fn);
    return b;
  };
  reveal = () => {
    if (!host.isConnected) (document.body || document.documentElement).append(host);
    panel.open = true;
    refreshLinkColors();
    try {
      if (typeof host.showPopover === 'function' && !host.matches(':popover-open')) host.showPopover();
    } catch {}
  };
  reveal();
  // Recover the panel if the site replaces the DOM while navigating.
  const mountObserver = new MutationObserver(() => {
    if (!host.isConnected && !document.getElementById(hostID)) reveal();
  });
  mountObserver.observe(document,{childList:true,subtree:true});

  function discover(doc, base) {
    const found = new Map();
    for (const a of doc.querySelectorAll('a[href]')) {
      const url = movieURL(a.getAttribute('href'),base);
      if (!url) continue;
      const poster = a.querySelector('img');
      const card = a.closest('article, li, .ml-item, .film-item, .movie-item, .item');
      const labels = [a.getAttribute('title'),a.getAttribute('aria-label'),
        poster?.getAttribute('alt'),a.textContent,
        card?.querySelector('h2,h3,h4,.title,.film-name')?.textContent].map(norm);
      const years = new Set((card?.textContent || '').match(/\b(?:19|20)\d{2}\b/g) || []);
      for (const [id,title,year,aliases=[],manual] of movies) {
        if (manual) continue;
        const names = [title,...aliases].map(norm);
        const hasYear = year && names.some(n=>labels.includes(n+' '+year) || labels.includes(year+' '+n));
        const exact = names.some(n=>labels.includes(n));
        // The two Fantastic Four films share a title. Require a visible year.
        if (!(hasYear || (exact && (title !== 'Fantastic Four' || years.has(String(year)))))) continue;
        if (!hasYear && year && years.size && !years.has(String(year))) continue;
        if (!found.has(id)) found.set(id,new Set());
        found.get(id).add(url.href);
      }
    }
    return found;
  }

  let scanning = false;
  async function scan(focus = Number(picker.value)) {
    if (scanning) return 0;
    scanning = true;
    const matches = new Map(), seen = new Set([location.href]), todo = [];
    const queue = raw => {
      const u = siteURL(raw);
      if (u?.origin === location.origin && !seen.has(u.href)) {
        seen.add(u.href);
        todo.push(u.href);
      }
    };
    const addPage = (doc, base) => {
      for (const [id,urls] of discover(doc,base)) {
        if (!matches.has(id)) matches.set(id,new Set());
        for (const url of urls) matches.get(id).add(url);
      }
      for (const a of doc.querySelectorAll('a[rel~="next"][href], .pagination a[href], .paging a[href]')) {
        const u = siteURL(a.getAttribute('href'),base);
        if (u && !movieURL(u.href)) queue(u.href);
      }
    };
    try {
      say('Scanning public title links…');
      const forms = Array.from(document.querySelectorAll('form[action]'));
      const form = forms.find(f => f.method.toLowerCase() === 'get' &&
        f.querySelector('input[type=search][name], input[name=keyword], input[name=q], input[name=search]'));
      const field = form?.querySelector('input[type=search][name], input[name=keyword], input[name=q], input[name=search]');
      const action = siteURL(form?.getAttribute('action'));
      if (field && action?.origin === location.origin && movies[focus] && !movies[focus][4]) {
        action.searchParams.set(field.name,movies[focus][1]);
        queue(action.href);
      }
      addPage(document,location.href);
      queue(location.origin+'/');
      for (let pages=0; pages<8 && todo.length; pages++) {
        try {
          const resp = await fetch(todo.shift(),{credentials:'omit',redirect:'error',
            signal:AbortSignal.timeout(2800)});
          if (resp.status === 403 || resp.status === 429) break;
          if (!resp.ok || !resp.headers.get('content-type')?.includes('text/html')) continue;
          addPage(new DOMParser().parseFromString(await resp.text(),'text/html'),resp.url);
        } catch {}
      }
      let added = 0;
      for (const [id,urls] of matches) {
        if (!state()[id]?.url && urls.size === 1) {
          save(id,{url:[...urls][0]});
          added++;
        }
      }
      say('Saved '+added+' new link(s). Ambiguous and special editions weren’t guessed.');
      return added;
    } finally { scanning = false; }
  }

  let generation = 0;
  function hydraMatches(i) {
    if (!hydra || i < 0 || movies[i][4]) return [];
    const [,title,year,aliases=[]] = movies[i];
    const names = new Set([title,...aliases].map(norm)), hits = new Set();
    for (const a of document.querySelectorAll('a[href]')) {
      const link = hydraURL(a.getAttribute('href'));
      if (!link) continue;
      const u = new URL(link.href);
      const slug = norm(u.pathname.split('/').filter(Boolean).pop());
      const card = a.closest('article, li, .card, .movie-card');
      const labels = [a.getAttribute('aria-label'),a.getAttribute('title'),
        a.querySelector('img')?.alt,a.textContent,
        card?.querySelector('h2,h3,h4')?.textContent,slug].map(norm);
      const years = new Set((card?.textContent || '').match(/\b(?:19|20)\d{2}\b/g) || []);
      const dated = year && labels.some(s=>s.endsWith(' '+year) && names.has(s.slice(0,-5)));
      if (dated || (labels.some(s=>names.has(s)) &&
        (title !== 'Fantastic Four' || years.has(String(year))) &&
        (!year || !years.size || years.has(String(year))))) hits.add(link.href);
    }
    return [...hits];
  }
  function openHydra(i,allowCatalogMatch=true) {
    const e = entry(i);
    const saved = hydraURL(e.hydraUrl) || hydraURL(e.url);
    if (saved) {
      if (hydra && onMovie(i)) probe(true);
      else location.assign(saved.href);
      return;
    }
    if (!movies[i][4] && hydra && allowCatalogMatch) {
      const hits = hydraMatches(i);
      if (hits.length === 1) {
        save(movies[i][0],{hydraUrl:hits[0]});
        location.assign(hits[0]);
        return;
      }
    }
    if (!hydraQueryMatches(i)) {
      location.assign(hydraSearch(movies[i][1]));
      return;
    }
    say('No unique HydraFlix match for '+movies[i][1]+'. Open the right title and choose Save link, or use Find on Prime.');
  }
  function primeMatches(i) {
    if (!primeSearchPage || i < 0 || movies[i][4]) return [];
    const [id,title,year,aliases=[]] = movies[i];
    const names = new Set([title,...aliases].map(norm)), matches = new Set();
    for (const a of document.querySelectorAll('a[href]')) {
      const link = primeURL(a.getAttribute('href'));
      if (!link) continue;
      const card = a.closest('article, li, [data-testid*="card"]');
      const labels = [a.getAttribute('aria-label'),a.getAttribute('title'),
        a.querySelector('img')?.alt,a.textContent,
        card?.querySelector('h2,h3,h4')?.textContent].map(norm);
      const cardYears = new Set((card?.textContent || '').match(/\b(?:19|20)\d{2}\b/g) || []);
      for (const label of labels) {
        const bare = label.replace(/^watch /,'').replace(/ (?:4k uhd|uhd|hd|4k|sd)$/,'');
        const hasYear = year && bare.endsWith(' '+year) && names.has(bare.slice(0,-5));
        if (hasYear || (names.has(bare) &&
          (title !== 'Fantastic Four' || cardYears.has(String(year))) &&
          (!year || cardYears.size === 0 || cardYears.has(String(year))))) matches.add(link.href);
      }
    }
    return [...matches];
  }
  const seriesHint = 'Watch the season yourself, then use Finished → Next. The queue will not advance after an episode.';
  function openSeries(i, provider) {
    const title = movies[i][1];
    const links = seriesLinks(entry(i),i);
    const saved = provider ? links.find(link=>link.provider===provider) : links[0];
    if (saved) {
      if (tvLink(location.href,i)?.href !== saved.href) location.assign(saved.href);
      else say(seriesHint);
      return;
    }
    if (provider === 'hydra' && !(hydraSearchPage &&
        norm(new URLSearchParams(location.search).get('s')) === norm(title.replace(/ — Season \d+$/,'')))) {
      return location.assign(hydraSearch(title.replace(/ — Season \d+$/,'')));
    }
    if (provider === 'prime' && !(primeSearchPage && norm(new URLSearchParams(location.search).get('phrase')) === norm(title))) {
      return location.assign(primeSearch(title));
    }
    if (provider === 'yes' && !yesSite) return location.assign('https://ww2.yesmovies.ag/#doom-find-yes='+movies[i][0]);
    say('TV: '+title+'. Choose the correct season and use Save link, or watch it separately. '+seriesHint);
  }
  async function openYes(i) {
    if (!movies[i]) return;
    if (!isSeries(i) && yesSite && scanning) return say('YesMovies scan is already running. Try again when it finishes.');
    const run = ++generation;
    setSlot(i);
    picker.value = String(i);
    if (isSeries(i)) return openSeries(i,'yes');
    const e = entry(i);
    const saved = movieURL(e.url);
    if (saved) {
      if (yesSite && onMovie(i)) probe(true);
      else location.assign(saved.href);
      return;
    }
    const [id,title,year,,manual] = movies[i];
    if (!yesSite) {
      location.assign('https://ww2.yesmovies.ag/#doom-find-yes='+id);
      return;
    }
    if (!manual) {
      await scan(i);
      if (run !== generation) return;
      const match = movieURL(entry(i).url);
      if (match) {
        if (onMovie(i)) probe(true);
        else location.assign(match.href);
        return;
      }
    }
    say(manual ? 'Special edition #'+(i+1)+': open the exact YesMovies page and choose Save link.' :
      'No unique YesMovies match for '+title+(year ? ' ('+year+')' : '')+'. If you find the page, use Save link.');
  }
  async function go(i, preferPrime=false, preferHydra=false) {
    const run = ++generation;
    if (i >= movies.length) {
      setSlot(-1);
      say('Queue finished.');
      return;
    }
    setSlot(i);
    picker.value = String(i);
    if (isSeries(i)) return openSeries(i,preferHydra ? 'hydra' : preferPrime ? 'prime' : undefined);
    if (preferHydra) return openHydra(i);
    if (!preferPrime && !atPrime && !hydra && !expectedAt(i) && !movies[i][4]) await scan(i);
    if (run !== generation) return;
    const e = entry(i);
    const free = movieURL(e.url) || hydraURL(e.hydraUrl) || hydraURL(e.url);
    const prime = primeURL(e.primeUrl) || primeURL(e.url);
    const u = preferPrime ? prime : free;
    if (!preferPrime && !u && !movies[i][4]) return openHydra(i);
    const [,title,year] = movies[i];
    const params = new URLSearchParams(location.search);
    const query = params.get('phrase') || params.get('k');
    const rightSearch = primeSearchPage && (!query || norm(query) === norm(title+(year ? ' '+year : '')));
    if (preferPrime && rightSearch && !u) {
      const exact = primeMatches(i);
      if (exact.length === 1) {
        save(movies[i][0],{primeUrl:exact[0]});
        return location.assign(exact[0]);
      }
      say('Pick the correct Prime result for #'+(i+1)+', then use Save link. No purchase is automatic.');
      return;
    }
    if (!u) {
      // Never substitute a theatrical cut for an extra/encore edition.
      if (movies[i][4]) {
        say('Special edition #'+(i+1)+': open the exact version and choose Save link.');
        return;
      }
      if (rightSearch) {
        say('On Prime search: open the correct result and choose Save link, or use Find on Prime to check for one exact match.');
        return;
      }
      return location.assign(primeSearch(movies[i][1],movies[i][2]));
    }
    const sameProvider = u.id ? atPrime : u.hydraId ? hydra : !atPrime && !hydra;
    if (!sameProvider || !onMovie(i)) location.assign(u.href);
    else probe(true);
  }

  btn('Start / Resume', () => void go(Number(picker.value)));
  btn('Find on YesMovies', () => void openYes(Number(picker.value)));
  btn('Find on HydraFlix', () => void go(Number(picker.value),false,true));
  btn('Find on Prime', () => void go(Number(picker.value),true));
  btn('Scan catalog', () => {
    if (atPrime) return void go(Number(picker.value),true);
    if (hydra) return void go(Number(picker.value),false,true);
    if (isSeries(Number(picker.value))) return void openYes(Number(picker.value));
    void scan();
  });
  btn('Save link', () => {
    const i = Number(picker.value);
    const raw = prompt((isSeries(i) ? 'Season or episode page' : 'Movie page')+' for #'+(i+1)+' '+movies[i][1],location.href);
    if (raw === null) return;
    if (isSeries(i)) {
      const link = tvLink(raw,i);
      if (!link) return say('Use a YesMovies show page, a HydraFlix episode from the right season, or a Prime Video title page.');
      const field = link.provider === 'yes' ? 'url' : link.provider === 'hydra' ? 'hydraUrl' : 'primeUrl';
      save(movies[i][0],{[field]:link.href});
      return say('Saved '+movies[i][1]+'. '+seriesHint);
    }
    const yes = movieURL(raw), prime = primeURL(raw), free = hydraURL(raw);
    if (!yes && !prime && !free) return say('Use a YesMovies, HydraFlix, or Prime Video movie page.');
    save(movies[i][0], prime ? {primeUrl:prime.href} : free ? {hydraUrl:free.href} : {url:yes.href});
    say('Saved #'+(i+1)+'. Choose Start / Resume to play it.');
  });
  const packBox = add('details',panel);
  packBox.className = 'watch-picker';
  add('summary',packBox,'Share links');
  add('p',packBox,'Link packs include title links only. Existing links and watch progress stay as they are.');
  const exportButton = add('button',packBox,'Export link pack');
  exportButton.type = 'button';
  exportButton.addEventListener('click',downloadLinkPack);
  const importButton = add('button',packBox,'Import link pack');
  importButton.type = 'button';
  const filePicker = add('input',packBox);
  filePicker.type = 'file';
  filePicker.accept = '.json,application/json';
  filePicker.hidden = true;
  filePicker.setAttribute('aria-label','Choose a Doom Watchlist link pack');
  importButton.addEventListener('click',() => filePicker.click());
  filePicker.addEventListener('change',async () => {
    const file = filePicker.files?.[0];
    filePicker.value = '';
    if (!file) return;
    try {
      if (file.size > maxPackBytes) throw Error('Link pack is too large.');
      const {added,kept} = importLinkPack(await file.text());
      say('Imported '+added+' link(s). Kept '+kept+' existing link(s). Watch progress unchanged.');
    } catch (e) { say('Import stopped: '+(e?.message || 'Could not read the file.')); }
  });

  btn('Finished → Next', () => {
    const i = slot();
    if (i < 0 || (!isSeries(i) && !onMovie(i))) return say('Start the queued title first.');
    if (isSeries(i) && Number(picker.value) !== i) return say('Select the active season before marking it finished.');
    save(movies[i][0],{watched:true});
    void go(i+1);
  });
  btn('Skip', () => void go((slot() < 0 ? Number(picker.value) : slot())+1));
  btn('Stop queue', () => { ++generation; setSlot(-1); say('Queue stopped.'); });

  const bound = new WeakSet();
  const tried = new WeakSet();
  function videos(doc, depth=0) {
    const list = [...doc.querySelectorAll('video')];
    if (depth < 2) for (const frame of doc.querySelectorAll('iframe')) {
      try { if (frame.contentDocument) list.push(...videos(frame.contentDocument,depth+1)); }
      catch {} // Cross-origin players are intentionally not controlled.
    }
    return list;
  }
  let activeVideo = null;
  let activeVideoSlot = -1;
  function probe(userClick=false) {
    const i = slot();
    if (i < 0 || isSeries(i) || !onMovie(i)) return;
    // Don't treat a short trailer, ad, or background clip as a completed film.
    // Reuse the player once found; avoid walking every iframe on every check.
    if (activeVideoSlot !== i || !activeVideo?.isConnected) activeVideo = null;
    const video = activeVideo || videos(document).reduce((best,v) =>
      Number.isFinite(v.duration) && v.duration >= 35*60 &&
      (!best || v.duration > best.duration) ? v : best, null);
    activeVideo = video;
    activeVideoSlot = i;
    if (!video) {
      if (userClick) say(atPrime ?
        'Use Prime’s Watch button, or choose and confirm any rental yourself. If needed, use Finished → Next when you’re done.' :
        hydra ? (movies[i][0] === 7 ?
          'Pick Vidpie for Silver Surfer if it’s available. If playback is in a separate player, use Finished → Next.' :
          'Pick a HydraFlix server yourself. If playback is in a separate player, use Finished → Next.') :
        'Waiting for the movie player. Use its Play button if needed; use Skip to advance manually.');
      return;
    }
    if (!bound.has(video)) {
      bound.add(video);
      video.addEventListener('ended',() => {
        const current = slot();
        if (current !== i || !onMovie(current) || !video.isConnected || !video.ended) return;
        save(movies[current][0],{watched:true});
        void go(current+1);
      });
    }
    if (!userClick && tried.has(video)) return;
    tried.add(video);
    if (video.ended) {
      say('This player is already at the end. Use Skip or replay it.');
      return;
    }
    // Prime’s Watch, Rent, Buy and subscription buttons stay under your control.
    if (atPrime && video.paused) {
      if (userClick) say('Press Watch on Prime yourself. No purchase or playback control is clicked.');
      return;
    }
    if (video.paused) video.play().then(
      () => say('Playing #'+(i+1)+'. Next movie opens when this one ends.'),
      () => say('Chrome blocked autoplay. Press Play on the movie player.')
    );
    else say('Playing #'+(i+1)+'. Next movie opens when this one ends.');
  }
  // Discovery is a visible-tab fallback. The ended listener still advances an
  // already-bound movie in a background tab without polling the DOM.
  let probeTimer = null;
  let suspended = false;
  function stopProbeTimer() {
    if (probeTimer !== null) clearTimeout(probeTimer);
    probeTimer = null;
  }
  function scheduleProbe() {
    stopProbeTimer();
    if (suspended || document.hidden) return;
    probeTimer = setTimeout(() => {
      probeTimer = null;
      probe();
      scheduleProbe();
    }, 5000);
  }
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && !suspended) probe();
    scheduleProbe();
  });
  window.addEventListener('pagehide', () => {
    suspended = true;
    stopProbeTimer();
    mountObserver.disconnect();
  });
  window.addEventListener('pageshow', () => {
    suspended = false;
    mountObserver.observe(document,{childList:true,subtree:true});
    if (!host.isConnected) reveal();
    if (!document.hidden) probe();
    scheduleProbe();
  });
  scheduleProbe();
  const resumeDisplay = () => {
    if (slot() < 0) return;
    if (isSeries(slot())) say(movies[slot()][1]+'. '+seriesHint+' Use Save link to keep the correct season page.');
    else if (onMovie(slot())) probe(true);
    else if (hydraQueryMatches(slot())) openHydra(slot());
    else if (hydra) say('HydraFlix fallback for '+movies[slot()][1]+'. Search or open its page and Save link.');
    else if (atPrime) say('Prime fallback for #'+(slot()+1)+'. Open the right title and Save link, or choose Find on Prime.');
  };
  const yesRequest = yesSite && /^#doom-find-yes=(\d+)$/.exec(location.hash);
  const yesIndex = yesRequest ? movies.findIndex(([id]) => id === Number(yesRequest[1])) : -1;
  if (yesIndex >= 0) {
    try { history.replaceState(history.state,'',location.pathname+location.search); } catch {}
    void openYes(yesIndex);
  } else resumeDisplay();
  try {
    GM_getTab(saved => {
      gmTab = saved || {};
      if (tabTouched) {
        gmTab.doomTitleId = movies[tab.doomSlot]?.[0] ?? -1;
        try { GM_saveTab(gmTab); } catch {}
      } else if (Number.isInteger(gmTab.doomTitleId) || Number.isInteger(gmTab.doomSlot)) {
        tab.doomSlot = indexForId(gmTab.doomTitleId ?? legacyIds[gmTab.doomSlot]);
        if (slot() >= 0) {
          picker.value = String(slot());
          resumeDisplay();
        }
      }
    });
  } catch {}
})();
