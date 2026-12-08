// Renders reference/stability.md of the site, in English and in Portuguese,
// from STABILITY.md and STABILITY.pt-BR.md at the root of the repository,
// which stay the source. Runs before `docusaurus start` and `build`.
import {readFileSync, writeFileSync, mkdirSync} from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';

const website = join(dirname(fileURLToPath(import.meta.url)), '..');
const repo = join(website, '..');

const pages = [
  {
    source: 'STABILITY.md',
    target: '../packages/trama_cli/doc/reference/stability.md',
    description: 'What stays stable between versions, what is a breaking change, and how apps and screens of different ages keep working together.',
  },
  {
    source: 'STABILITY.pt-BR.md',
    target: 'i18n/pt-BR/docusaurus-plugin-content-docs/current/reference/stability.md',
    description: 'O que fica estável entre versões, o que é uma quebra e como apps e telas de idades diferentes continuam funcionando juntos.',
  },
];

for (const {source, target, description} of pages) {
  const text = readFileSync(join(repo, source), 'utf8');
  const lines = text.split('\n');
  const title = lines.shift().replace(/^#\s+/, '').trim();
  const body = lines
    .join('\n')
    // The line that links the other language: the site has its own switch.
    .replace(/^\[(English|Português)\]\(STABILITY(\.pt-BR)?\.md\)\n/m, '')
    // Links to pages of the site become links between Markdown files, so
    // they stay in the locale of the page and the build checks them.
    .replace(
      /\]\(https:\/\/trama\.arvidev\.com\/(?:pt-BR\/)?docs\/([^)#]*?)\/?(#[^)]*)?\)/g,
      (_, path, anchor = '') => `](../${path}.md${anchor})`,
    )
    .replace(/^\n+/, '');
  const page = [
    '---',
    `title: ${title}`,
    `description: ${description}`,
    `custom_edit_url: https://github.com/arvidev/trama/blob/main/${source}`,
    '---',
    '',
    `<!-- Generated from ${source} by website/scripts/sync-stability.mjs: edit that file. -->`,
    '',
    body,
  ].join('\n');
  mkdirSync(dirname(join(website, target)), {recursive: true});
  writeFileSync(join(website, target), page);
}
