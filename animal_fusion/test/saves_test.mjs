// Checks web/saves.js: node --test test/saves_test.mjs
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import vm from 'node:vm';

const code = readFileSync(new URL('../web/saves.js', import.meta.url), 'utf8');

class Storage {
  constructor(map = new Map()) { this.map = map; }
  get length() { return this.map.size; }
  key(i) { return [...this.map.keys()][i]; }
  getItem(k) { return this.map.get(k) ?? null; }
  setItem(k, v) { this.map.set(k, String(v)); }
  removeItem(k) { this.map.delete(k); }
}

// One place for data that several devices share.
function account({delay = 0, cached = 0, broken = false} = {}) {
  const docs = new Map();
  const wait = ms => new Promise(done => setTimeout(done, ms));
  const shelf = {
    doc: id => ({set: async data => { if (broken) throw {code: 'invalid_argument'}; docs.set(id, data); }}),
    async get() {
      await wait(delay);
      const fromCache = cached-- > 0;
      return {metadata: {fromCache}, docs: fromCache ? [] : [...docs].map(([id, d]) => ({id, data: () => d}))};
    },
  };
  return {docs, use: async name => name === 'db' ? {collection: path => (assert.equal(path, 'data/users/me'), shelf)} : {id: async () => 'me'}};
}

// Time runs a thousand times faster on a device than for us.
function device({storage = new Storage(), claude, now = 1000} = {}) {
  const heard = {}, listen = (name, f) => { heard[name] = f; };
  const d = {storage, reloads: 0, now, heard, warned: []};
  const window = {claude};
  const document = {hidden: false, addEventListener: listen};
  vm.runInNewContext(code, {
    window, document, localStorage: storage, addEventListener: listen, clearTimeout,
    console: {warn: (...a) => d.warned.push(a)}, location: {reload: () => { d.reloads++; }},
    setTimeout: (f, ms = 0) => setTimeout(f, ms / 100), Date: {now: () => d.now},
  });
  d.saves = window.gameSaves;
  d.load = async () => JSON.parse(await d.saves.load());
  d.see = hidden => { document.hidden = hidden; return heard.visibilitychange(); };
  return d;
}

const soon = (ms = 160) => new Promise(done => setTimeout(done, ms));
const blocked = new Proxy({}, {get() { throw new Error('no storage'); }});

test('keeps games in the browser when there is no account', async () => {
  const a = device();
  assert.deepEqual(await a.load(), {values: {}, kept: true});
  a.saves.set('1/zoo', '"x"');
  a.saves.set('caught', '["lion"]');
  a.saves.set('1/zoo', null);
  const b = device({storage: a.storage});
  assert.deepEqual(await b.load(), {values: {caught: ['lion']}, kept: true});
});

test('says so when nothing can be kept', async () => {
  assert.deepEqual(await device({storage: blocked}).load(), {values: {}, kept: false});
});

test('carries games from one device to another, and what was deleted stays deleted', async () => {
  const mine = account(), a = device({claude: mine});
  await a.load();
  a.saves.set('5/zoo', '"day 1"');
  a.saves.set('5/name', '"สวน"');
  await soon();
  const b = device({claude: mine, now: 2000, storage: blocked});
  assert.deepEqual(await b.load(), {values: {'5/zoo': 'day 1', '5/name': 'สวน'}, kept: true});
  b.saves.set('5/name', null);
  b.saves.set('5/zoo', '"day 2"');
  await soon();
  const again = device({claude: mine, storage: a.storage, now: 3000});
  assert.deepEqual((await again.load()).values, {'5/zoo': 'day 2'});
});

test('sends a game that was begun without the account', async () => {
  const a = device();
  await a.load();
  a.saves.set('5/zoo', '"day 3"');
  const mine = account();
  await device({claude: mine, storage: a.storage}).load();
  await soon();
  assert.equal(mine.docs.get('5:zoo').v, '"day 3"');
});

test('does not send an old game over a newer one after an old answer', async () => {
  const mine = account({cached: 2});
  mine.docs.set('5:zoo', {v: '"day 9"', t: 900});
  const storage = new Storage(new Map([['animal-fusion/5/zoo', '{"v":"\\"day 1\\"","t":100}']]));
  assert.equal((await device({claude: mine, storage}).load()).values['5/zoo'], 'day 9');
  await soon();
  assert.equal(mine.docs.get('5:zoo').v, '"day 9"');
});

test('begins again when a slow account turns out to know more', async () => {
  const mine = account({delay: 120});
  mine.docs.set('5:zoo', {v: '"day 9"', t: 900});
  const a = device({claude: mine});
  assert.deepEqual((await a.load()).values, {});
  a.saves.set('6/zoo', '"new"');
  await soon();
  assert.equal(a.reloads, 1);
  assert.equal(mine.docs.get('5:zoo').v, '"day 9"');
  const next = device({claude: mine, storage: a.storage});
  assert.deepEqual((await next.load()).values, {'5/zoo': 'day 9', '6/zoo': 'new'});
});

test('looks for news when it is back in sight, and sends the last changes when it goes', async () => {
  const mine = account(), a = device({claude: mine});
  await a.load();
  a.saves.set('5/zoo', '"day 1"');
  await a.see(true);
  await soon(20);
  assert.equal(mine.docs.get('5:zoo').v, '"day 1"');
  a.now += 60000;
  await a.see(false);
  assert.equal(a.reloads, 0);
  await a.see(true);
  mine.docs.set('5:zoo', {v: '"day 4"', t: a.now + 5});
  a.now += 60000;
  await a.see(false);
  assert.equal(a.reloads, 1);
});

test('plays on when the account takes nothing', async () => {
  const a = device({claude: account({broken: true})});
  await a.load();
  a.saves.set('5/zoo', '"day 1"');
  await soon();
  assert.equal(a.warned.length, 1);
  assert.equal((await device({storage: a.storage}).load()).values['5/zoo'], 'day 1');
});
