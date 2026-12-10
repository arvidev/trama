// Checks the site before it is published, with no dependencies:
//
//   node scripts/check.mjs
//
// - every link and file a page points to with a root path (/…) exists;
// - every page in English has its twin in Portuguese (/pt-BR/…) and back;
// - every page listed in assets/nav.js exists in both languages.
//
// Exits with 1 and lists the problems when there is one.
import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const problems = [];

const pages = [];
const walk = (dir) => {
  for (const name of readdirSync(dir)) {
    if (name === 'scripts' || name === 'node_modules' || name.startsWith('.')) continue;
    const path = join(dir, name);
    if (statSync(path).isDirectory()) walk(path);
    else if (name.endsWith('.html')) pages.push(relative(root, path));
  }
};
walk(root);

const resolves = (url) => {
  const clean = decodeURI(url.split('#')[0].split('?')[0]);
  if (clean === '/') return existsSync(join(root, 'index.html'));
  const path = join(root, clean);
  if (clean.endsWith('/')) return existsSync(join(path, 'index.html'));
  return existsSync(path) && statSync(path).isFile();
};

for (const page of pages) {
  const html = readFileSync(join(root, page), 'utf8');
  for (const [, url] of html.matchAll(/\b(?:href|src)="(\/[^"]*)"/g)) {
    if (!resolves(url)) problems.push(`${page}: ${url} does not exist`);
    else if (!url.split(/[#?]/)[0].endsWith('/') && !/\.[a-z0-9]+$/i.test(url.split(/[#?]/)[0])) {
      problems.push(`${page}: ${url} should end with "/"`);
    }
  }
}

const isPt = (p) => p.startsWith('pt-BR/');
for (const page of pages) {
  if (page === '404.html') continue;
  const twin = isPt(page) ? page.slice('pt-BR/'.length) : 'pt-BR/' + page;
  if (!existsSync(join(root, twin))) problems.push(`${page}: no twin at ${twin}`);
}

const context = { window: {} };
vm.runInNewContext(readFileSync(join(root, 'assets/nav.js'), 'utf8'), context);
for (const [part, groups] of Object.entries(context.window.TRAMA_NAV)) {
  for (const group of groups) {
    for (const item of group.items) {
      for (const p of ['/', '/pt-BR/']) {
        if (!resolves(p + item.path)) problems.push(`nav.js (${part}): ${p}${item.path} does not exist`);
      }
      if (!item.en || !item.pt) problems.push(`nav.js (${part}): ${item.path} needs en and pt titles`);
    }
  }
}

if (problems.length) {
  console.error(problems.join('\n'));
  console.error(`\n${problems.length} problem(s).`);
  process.exit(1);
}
console.log(`${pages.length} pages checked, no problems.`);
