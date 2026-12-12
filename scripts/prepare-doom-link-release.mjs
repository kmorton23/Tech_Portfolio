#!/usr/bin/env node
// Prepare a Doom Watchlist release from an exported link pack. No network or Git writes.
import { readFileSync, writeFileSync, statSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { parseArgs } from 'node:util';

try {
  const { values, positionals } = parseArgs({
    options: {
      version: { type: 'string' },
      apply: { type: 'boolean' },
      'approve-public-links': { type: 'boolean' }
    },
    allowPositionals: true
  });
  if (positionals.length !== 1 || !values.version) {
    throw Error('Usage: node scripts/prepare-doom-link-release.mjs PACK.json --version X.Y.Z [--apply --approve-public-links]');
  }
  if (values.apply && !values['approve-public-links']) {
    throw Error('Preview and review the pack first. Applying requires --approve-public-links because the release repository is public.');
  }
  const [file] = positionals;
  const maxBytes = 128 * 1024;
  if (!statSync(file).isFile() || statSync(file).size > maxBytes) throw Error('Use a link-pack file under 128 KiB.');
  const packText = readFileSync(file,'utf8');
  if (Buffer.byteLength(packText) > maxBytes) throw Error('Link pack exceeds 128 KiB.');
  const doc = JSON.parse(packText.replace(/^\uFEFF/,''));
  const record = v => v !== null && typeof v === 'object' && !Array.isArray(v);
  if (!record(doc) || doc.format !== 'doom-watchlist-links' || doc.version !== 1 || !record(doc.titles)) {
    throw Error('Use a Doom Watchlist v1 link pack exported from the userscript.');
  }

  const versionPath = new URL('../Doom-Watchlist/VERSION',import.meta.url);
  const sourcePath = new URL('../Doom-Watchlist/doom-watchlist.user.js',import.meta.url);
  const previousVersionFile = readFileSync(versionPath,'utf8');
  const previous = previousVersionFile.trim();
  const semver = /^(?:0|[1-9]\d{0,7})\.(?:0|[1-9]\d{0,7})\.(?:0|[1-9]\d{0,7})$/;
  if (!semver.test(values.version) || !semver.test(previous)) throw Error('Use MAJOR.MINOR.PATCH versions.');
  const a = values.version.split('.').map(Number);
  const b = previous.split('.').map(Number);
  const firstDifference = a.findIndex((n,i)=>n!==b[i]);
  if (firstDifference < 0 || a[firstDifference] < b[firstDifference]) throw Error('The new version must be higher.');

  const original = readFileSync(sourcePath,'utf8');
  const headerVersion = /^\/\/ @version[ \t]+([^\r\n]+)$/m;
  if (original.match(headerVersion)?.[1].trim() !== previous) throw Error('Source @version and VERSION disagree.');
  const seasons = new Map([[15,1],[16,2],[17,1],[19,1],[20,1],[21,1]]);
  const fields = ['url','hydraUrl','primeUrl'];
  const defaults = {};
  let count = 0;
  for (const [id,entry] of Object.entries(doc.titles)) {
    if (!/^(?:[1-9]|[12]\d|3[0-4])$/.test(id) || !record(entry)) throw Error('Invalid title entry.');
    for (const [field,raw] of Object.entries(entry)) {
      if (!fields.includes(field) || typeof raw !== 'string' || raw.length > 768 || !/^https:\/\//i.test(raw)) {
        throw Error('Invalid provider link for title #'+id);
      }
      const u = new URL(raw);
      if (u.protocol !== 'https:' || u.username || u.password || u.port ||
          !/^\/[A-Za-z0-9._~%\/-]+$/.test(u.pathname)) throw Error('Unsafe URL for title #'+id);
      const season = seasons.get(Number(id));
      let clean;
      if (field === 'url' && (u.hostname === 'yesmovies.ag' || u.hostname.endsWith('.yesmovies.ag'))) {
        const pattern = season ? /^\/(?:tv|tv-show|series|show|watch-series|watch-tv|episode|film)\/[^/]+(?:\/[^/]+)*\/?$/i :
          /^\/(?:movie|film|watch-movie)\/[^/]+\/?$/i;
        if (pattern.test(u.pathname)) clean = u.origin+u.pathname;
      } else if (field === 'hydraUrl' && ['hydraflix.cc','www.hydraflix.cc'].includes(u.hostname)) {
        const m = /^\/watch\/tv\/\d+\/(\d+)\/\d+\/[a-z0-9-]+\/?$/i.exec(u.pathname);
        if (season ? m && Number(m[1]) === season : /^\/watch\/movie\/\d+\/[a-z0-9-]+\/?$/i.test(u.pathname)) {
          clean = u.origin+u.pathname;
        }
      } else if (field === 'primeUrl' && ['primevideo.com','www.primevideo.com','www.amazon.com'].includes(u.hostname)) {
        const pattern = u.hostname === 'www.amazon.com' ? /^\/gp\/video\/detail\/([A-Z0-9]{10,35})(?:\/|$)/i :
          /\/detail\/([A-Z0-9]{10,35})(?:\/|$)/i;
        const titleId = pattern.exec(u.pathname)?.[1];
        if (titleId) clean = 'https://www.primevideo.com/detail/'+titleId.toUpperCase();
      }
      if (!clean) throw Error('Unexpected title or season URL for #'+id+' ('+field+').');
      (defaults[id] ??= {})[field] = clean;
      count++;
    }
  }
  if (!count) throw Error('The link pack is empty. No release prepared.');

  const start = '  // BEGIN RELEASE LINK DEFAULTS';
  const end = '  // END RELEASE LINK DEFAULTS';
  const renderBlock = links => start+'\n  const bundledLinks = '+JSON.stringify(links,null,2).replace(/\n/g,'\n  ')+';\n'+end;
  const declared = original.split(start).length-1;
  const finished = original.split(end).length-1;
  const stateAnchor = '  const state = () => {';
  const mergeAnchor = '    const all = {...saved};';
  if (declared !== finished || declared > 1 || original.split(stateAnchor).length !== 2 ||
      original.split(mergeAnchor).length !== 2) throw Error('Unexpected userscript layout. No files changed.');
  let updated;
  if (declared) {
    const left = original.indexOf(start), right = original.indexOf(end);
    if (right < left) throw Error('Malformed release defaults block.');
    const oldBlock = original.slice(left+start.length,right).trim();
    if (!oldBlock.startsWith('const bundledLinks = ') || !oldBlock.endsWith(';')) throw Error('Malformed release defaults block.');
    const existing = JSON.parse(oldBlock.slice('const bundledLinks = '.length,-1));
    const merged = {...existing};
    for (const [id,links] of Object.entries(defaults)) merged[id] = {...existing[id],...links};
    updated = original.slice(0,left)+renderBlock(merged)+original.slice(right+end.length);
  } else {
    updated = original.replace(stateAnchor,()=>renderBlock(defaults)+'\n'+stateAnchor)
      .replace(mergeAnchor,()=>mergeAnchor+'\n    for (const [id,links] of Object.entries(bundledLinks)) all[id] = {...links,...all[id]};');
  }
  updated = updated.replace(headerVersion,()=> '// @version      '+values.version);
  const checked = spawnSync(process.execPath,['--check','-'],{input:updated,encoding:'utf8'});
  if (checked.status !== 0) throw Error('The prepared userscript failed the syntax check.');

  console.log(values.version+': '+count+' URL(s) across '+Object.keys(defaults).length+' titles in the pack. Unlisted titles remain unchanged.');
  if (values.apply) {
    writeFileSync(sourcePath,updated);
    try { writeFileSync(versionPath,values.version+'\n'); } catch (error) {
      writeFileSync(sourcePath,original);
      throw error;
    }
    console.log('Prepared the source and VERSION locally. Review the diff and changelog before pushing to GitHub.');
  } else {
    console.log('Preview only. No files, Git refs, or browser settings changed.');
  }
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
