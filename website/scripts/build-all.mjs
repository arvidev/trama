// Builds the deployable folder of the site: the API reference of the
// packages (dartdoc) and the site in every locale.
//
//   npm run build:all          dartdoc + site  -> website/build
//   npm run build:all -- --skip-api   the site only, keeping the API of a
//                                     previous run (website/.api)
//
// dartdoc runs with `fvm dart` when FVM is installed and the repository
// pins a Flutter version (.fvmrc), else with `dart`; set DART to choose
// another command ("DART='fvm dart'").
import {spawnSync} from 'node:child_process';
import {
  appendFileSync,
  cpSync,
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import {dirname, join} from 'node:path';
import {fileURLToPath} from 'node:url';

const website = join(dirname(fileURLToPath(import.meta.url)), '..');
const repo = join(website, '..');
const api = join(website, '.api');
const build = join(website, 'build');

// The packages with a public Dart API. trama_cli is an executable and
// trama_lint an analyzer plugin: their pages on the site document them.
const packages = [
  ['trama_core', 'Pure Dart core: protocol, expressions, contracts, registry, loading, session and the base of the DSL.'],
  ['trama', 'The contracts and DSL classes of the components, and the export over them.'],
  ['trama_flutter', 'The Flutter renderer: TramaFlutter, TramaScreen, TramaView, navigation both ways.'],
  ['trama_components', 'The builders of the components, with and without Material.'],
];

function run(command, args, cwd) {
  console.log(`\n$ ${[command, ...args].join(' ')}  (in ${cwd})`);
  const result = spawnSync(command, args, {cwd, stdio: 'inherit', shell: false});
  if (result.error) throw result.error;
  if (result.status !== 0) process.exit(result.status ?? 1);
}

function dartCommand() {
  if (process.env.DART) {
    const [command, ...args] = process.env.DART.split(/\s+/).filter(Boolean);
    return [command, args];
  }
  const fvm = spawnSync('fvm', ['--version'], {stdio: 'ignore'});
  if (fvm.status === 0 && existsSync(join(repo, '.fvmrc'))) return ['fvm', ['dart']];
  return ['dart', []];
}

// dartdoc pages load two web fonts from Google Fonts, and the READMEs show
// badges from other hosts. The site loads nothing from other hosts, so they
// go away: the code font falls back
// to the monospace fonts of the system, and the few icons that used the
// Material Symbols font become plain characters.
const fontLinks = /^\s*<link[^>]*fonts\.(?:googleapis|gstatic)\.com[^>]*>\n/gm;
// The badges of the READMEs are images on other hosts: keep their links,
// with the alt text in place of the image.
const remoteImages = /<img src="https?:\/\/[^"]*" alt="([^"]*)">/g;
const iconCss = `
/* Added by website/scripts/build-all.mjs: icons without the web font. */
.material-symbols-outlined { font-size: 0 !important; }
.material-symbols-outlined::before { font-size: 20px; font-family: system-ui, sans-serif; }
#sidenav-left-toggle::before { content: "\\2630"; font-size: 24px; }
#light-theme-button::before { content: "\\2600"; }
#dark-theme-button::before { content: "\\263E"; }
.copy-button .material-symbols-outlined::before { content: "\\29C9"; font-size: 16px; }
.markdown-alert .markdown-alert-title::before { font: inherit; content: none; }
`;

function withoutWebFonts(dir) {
  for (const entry of readdirSync(dir, {withFileTypes: true})) {
    const path = join(dir, entry.name);
    if (entry.isDirectory()) {
      withoutWebFonts(path);
    } else if (entry.name.endsWith('.html')) {
      const html = readFileSync(path, 'utf8');
      const clean = html.replace(fontLinks, '').replace(remoteImages, '$1');
      if (clean !== html) writeFileSync(path, clean);
    } else if (entry.name === 'styles.css' && dir.endsWith('static-assets')) {
      appendFileSync(path, iconCss);
    }
  }
}

const skipApi = process.argv.includes('--skip-api');

if (!skipApi) {
  const [dart, prefix] = dartCommand();
  rmSync(api, {recursive: true, force: true});
  for (const [name] of packages) {
    run(dart, [...prefix, 'doc', '--output', join(api, name)], join(repo, 'packages', name));
    withoutWebFonts(join(api, name));
  }
} else if (!existsSync(api)) {
  console.error('--skip-api needs the dartdoc output of a previous run in website/.api');
  process.exit(1);
}

// docusaurus build empties build/ first, so the API is copied after it.
run('npm', ['run', 'build'], website);

// Every locale gets a copy of static/.htaccess; the one of a locale folder
// points its 404 page to the page of that locale.
for (const locale of ['pt-BR']) {
  const htaccess = join(build, locale, '.htaccess');
  if (existsSync(htaccess)) {
    writeFileSync(
      htaccess,
      readFileSync(htaccess, 'utf8').replace('ErrorDocument 404 /404.html', `ErrorDocument 404 /${locale}/404.html`),
    );
  }
}

mkdirSync(join(build, 'api'), {recursive: true});
for (const [name] of packages) {
  cpSync(join(api, name), join(build, 'api', name), {recursive: true});
}

const items = packages
  .map(([name, text]) => `      <li><a href="/api/${name}/"><code>${name}</code></a>: ${text}</li>`)
  .join('\n');
writeFileSync(
  join(build, 'api', 'index.html'),
  `<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>API reference | trama</title>
    <style>
      body { font-family: system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; max-width: 46rem; margin: 3rem auto; padding: 0 1rem; line-height: 1.6; color: #1c1e21; }
      a { color: #2e6b4f; }
      li { margin: 0.5rem 0; }
    </style>
  </head>
  <body>
    <p><a href="/">trama</a> / API reference</p>
    <h1>API reference</h1>
    <p>The dartdoc of the packages with a public Dart API, generated from the source of this version.
       The guides are in the <a href="/docs/intro/">documentation</a>.</p>
    <ul>
${items}
    </ul>
  </body>
</html>
`,
);

console.log(`\nThe site and its API reference are in ${build}`);
