// Builds the front page in English, Odia and Hindi from one template.
//   node build.mjs            -> public/index.html, public/or/index.html, public/hi/index.html
// Edit src/template.html and src/strings/<lang>.json, never the generated pages.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const template = readFileSync(join(here, 'src/template.html'), 'utf8');
const logo = readFileSync(join(here, 'src/logo.svg'), 'utf8').trim();
const credits = readFileSync(join(here, 'src/credits.html'), 'utf8').trim();

const langs = [
  { code: 'en', dir: '', base: '', native: 'English' },
  { code: 'or', dir: 'or', base: '../', native: 'ଓଡ଼ିଆ' },
  { code: 'hi', dir: 'hi', base: '../', native: 'हिन्दी' },
];

const esc = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const get = (obj, path) => path.split('.').reduce((o, k) => (o == null ? undefined : o[k]), obj);

for (const lang of langs) {
  const t = JSON.parse(readFileSync(join(here, `src/strings/${lang.code}.json`), 'utf8'));
  const href = (target) => (lang.base + (target.dir ? `${target.dir}/` : '')) || './';
  const parts = {
    base: lang.base,
    logo,
    credits: credits.replaceAll('{{base}}', lang.base),
    fontPreload:
      lang.code === 'or'
        ? `<link rel="preload" href="${lang.base}fonts/noto-oriya.woff2" as="font" type="font/woff2" crossorigin>`
        : lang.code === 'hi'
          ? `<link rel="preload" href="${lang.base}fonts/noto-devanagari.woff2" as="font" type="font/woff2" crossorigin>`
          : '',
    indicFace:
      lang.code === 'or'
        ? `@font-face { font-family: "Noto Sans Oriya"; src: url("${lang.base}fonts/noto-oriya.woff2") format("woff2"); font-weight: 400 600; font-display: swap; unicode-range: U+0B00-0B7F, U+0964-0965, U+200C-200D, U+25CC; }`
        : lang.code === 'hi'
          ? `@font-face { font-family: "Noto Sans Devanagari"; src: url("${lang.base}fonts/noto-devanagari.woff2") format("woff2"); font-weight: 400 600; font-display: swap; unicode-range: U+0900-097F, U+1CD0-1CFF, U+A8E0-A8FF, U+200C-200D, U+25CC; }`
          : '',
    indicFamily: lang.code === 'or' ? '"Noto Sans Oriya", ' : lang.code === 'hi' ? '"Noto Sans Devanagari", ' : '',
    langLinks: langs
      .map((l) =>
        l.code === lang.code
          ? `<a href="${href(l)}" lang="${l.code}" aria-current="true">${l.native}</a>`
          : `<a href="${href(l)}" lang="${l.code}" hreflang="${l.code}">${l.native}</a>`,
      )
      .join(''),
    shopRows: t.shopList
      .map(
        ([name, where, kind, state], i) =>
          `<li${i === 0 ? ' class="on"' : ''}><span class="dw-list__name">${esc(name)}</span><span class="chip chip--${state}">${esc(t.status[state])}</span><span class="pc-sub">${esc(where)} · ${esc(kind)}</span></li>`,
      )
      .join('\n            '),
    priceRows: t.priceList
      .map(
        ([name, price, ready]) =>
          `<li><span class="dw-prices__name">${esc(name)}</span><b>${esc(price)}</b><span class="dw-prices__ready">${esc(ready)}</span></li>`,
      )
      .join('\n              '),
    measureRows: t.measures
      .map(([k, v]) => `<div class="pc-row"><span>${esc(k)}</span><b>${esc(v)}</b></div>`)
      .join(''),
    dayCells: t.days
      .map(([d, n, s]) => `<span class="dw-day${s ? ` dw-day--${s}` : ''}"><small>${esc(d)}</small>${esc(n)}</span>`)
      .join(''),
    faqItems: t.faq.items
      .map(([q, a]) => `<div class="faq__item"><h3>${esc(q)}</h3><p>${esc(a)}</p></div>`)
      .join('\n          '),
  };
  const html = template.replace(/\{\{([a-zA-Z0-9_.]+)\}\}/g, (m, key) => {
    if (key in parts) return parts[key];
    const v = get(t, key);
    if (v === undefined) throw new Error(`${lang.code}: missing string ${key}`);
    return esc(v);
  });
  const out = join(here, 'public', lang.dir, 'index.html');
  mkdirSync(dirname(out), { recursive: true });
  writeFileSync(out, html);
  console.log(`wrote ${out.replace(`${here}/`, '')}`);
}
