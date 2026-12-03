// Runs the real assets/archive-filter.js against a minimal fake DOM built from the
// generated Archive model (.tag-fixture/model.json). Not a real browser check.
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');
const assert = require('assert');

const root = path.resolve(__dirname, '..');
const model = JSON.parse(fs.readFileSync(path.join(root, '.tag-fixture/model.json'), 'utf8'));
const code = fs.readFileSync(path.join(root, '.tag-fixture/site/assets/archive-filter.js'), 'utf8');

function el(extra) {
  const listeners = {};
  return Object.assign({
    hidden: false, textContent: '', value: '', listeners,
    addEventListener(type, fn) { listeners[type] = fn; },
    focus() { this.focused = true; },
  }, extra);
}

function run(search) {
  const select = el({
    options: model.options.map((o) => ({ value: o.value, textContent: o.text })),
    appendChild(o) { this.options.push(o); },
  });
  const form = el({ hidden: true });
  const reset = el({ hidden: true });
  const status = el({ hidden: true });
  const years = {};
  const entries = model.entries.map((e) => {
    const y = years[e.year] || (years[e.year] = el({ items: [] }));
    const entry = el({ getAttribute: () => e.dataTags, title: e.title });
    y.items.push(entry);
    return entry;
  });
  Object.values(years).forEach((y) => { y.querySelectorAll = () => y.items; });
  const ids = { 'tag-filter': form, 'tag-select': select, 'tag-reset': reset, 'tag-status': status };
  const location = { search, pathname: '/shoshibanana/archive/' };
  const history = { replaceState(_s, _t, url) { location.search = url.includes('?') ? url.slice(url.indexOf('?')) : ''; this.url = url; } };
  const document = {
    getElementById: (id) => ids[id] || null,
    createElement: () => ({ value: '', textContent: '' }),
    querySelectorAll: (sel) => (sel === '.archive-entry' ? entries : Object.values(years)),
  };
  vm.runInNewContext(code, { document, window: { location, history }, URLSearchParams, JSON, Array, String });
  const shown = () => entries.filter((e) => !e.hidden).map((e) => e.title);
  return { select, form, reset, status, years, shown, history, location };
}

const all = model.entries.map((e) => e.title);
let s = run('');
assert.deepStrictEqual(s.shown(), all, 'unfiltered shows every post incl. untagged');
assert.strictEqual(s.form.hidden, false, 'controls revealed once script runs');
assert.strictEqual(s.reset.hidden, true);
assert.match(s.status.textContent, /Showing all 4 posts/);

// Follow every generated tag link: exactly the posts carrying that tag show.
for (const e of model.entries) {
  for (const link of e.links) {
    const q = link.href.slice(link.href.indexOf('?'));
    s = run(q);
    const expected = model.entries.filter((x) => x.links.some((l) => l.text === link.text)).map((x) => x.title);
    assert.deepStrictEqual(s.shown(), expected, `link for ${link.text}`);
    assert.strictEqual(s.select.value, link.text);
    assert.strictEqual(s.reset.hidden, false);
  }
}

// Years with no visible entries are hidden.
s = run('?tag=games');
assert.deepStrictEqual(s.shown(), ['Game post']);
assert.strictEqual(s.years['2025'].hidden, true);
assert.strictEqual(s.years['2026'].hidden, false);

// Special characters survive URL round trip; label never interpreted.
s = run('?tag=' + encodeURIComponent(model.special));
assert.deepStrictEqual(s.shown(), ['Special tag post']);

// Initial but empty tag: honest empty state, then reset.
s = run('?tag=crafting');
assert.strictEqual(s.shown().length, 1);
s = run('?tag=games');
s.select.value = 'books';
s.select.listeners.change();
assert.deepStrictEqual(s.shown(), ['Book & Craft <i>']);
assert.strictEqual(s.history.url, '/shoshibanana/archive/?tag=books');
s.reset.listeners.click();
assert.deepStrictEqual(s.shown(), all);
assert.strictEqual(s.history.url, '/shoshibanana/archive/');
assert.strictEqual(s.select.focused, true);

// Unknown / empty tag shows an honest no-results message, not a blank page.
s = run('?tag=nope');
assert.deepStrictEqual(s.shown(), []);
assert.match(s.status.textContent, /No posts tagged .nope. yet/);
assert.strictEqual(s.select.value, 'nope');

console.log('archive-filter behavior tests passed');
