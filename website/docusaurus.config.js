// @ts-check
import {themes as prismThemes} from 'prism-react-renderer';

const repo = 'https://github.com/arvidev/trama';

// The API reference is dartdoc, copied to /api/ by scripts/build-all.mjs
// after the site is built. It lives outside Docusaurus, so the links to it
// are plain HTML: they work from both locales and the link checker skips
// them.
const apiPackages = ['trama_core', 'trama', 'trama_flutter', 'trama_components'];
const apiLink = (label, path) =>
  `<a class="dropdown__link" href="/api/${path}">${label}</a>`;

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: 'trama',
  tagline: 'Server-Driven UI for Flutter, written in Dart',
  favicon: 'img/favicon.svg',

  url: 'https://trama.arvidev.com',
  baseUrl: '/',
  // Every page is <route>/index.html and every link ends with "/", so a
  // plain static server (Apache) serves the folder index without a
  // redirect.
  trailingSlash: true,

  onBrokenLinks: 'throw',
  onBrokenAnchors: 'throw',
  onDuplicateRoutes: 'throw',

  markdown: {
    // .md pages are CommonMark (braces and angle brackets are text);
    // only .mdx pages are MDX.
    format: 'detect',
    mermaid: true,
    hooks: {
      onBrokenMarkdownLinks: 'throw',
      onBrokenMarkdownImages: 'throw',
    },
  },

  i18n: {
    defaultLocale: 'en',
    locales: ['en', 'pt-BR'],
    localeConfigs: {
      en: {label: 'English', htmlLang: 'en'},
      'pt-BR': {label: 'Português (Brasil)', htmlLang: 'pt-BR'},
    },
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          sidebarPath: './sidebars.js',
          editUrl: `${repo}/tree/main/website/`,
          editLocalizedFiles: true,
        },
        blog: false,
        theme: {customCss: './src/css/custom.css'},
      }),
    ],
  ],

  themes: [
    '@docusaurus/theme-mermaid',
    [
      '@easyops-cn/docusaurus-search-local',
      /** @type {import('@easyops-cn/docusaurus-search-local').PluginOptions} */
      ({
        hashed: true,
        language: ['en', 'pt'],
        indexDocs: true,
        indexBlog: false,
        indexPages: false,
        docsRouteBasePath: '/docs',
        highlightSearchTermsOnTargetPage: false,
        explicitSearchResultPath: true,
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      colorMode: {respectPrefersColorScheme: true},
      navbar: {
        title: 'trama',
        items: [
          {type: 'docSidebar', sidebarId: 'docs', position: 'left', label: 'Docs'},
          {
            type: 'dropdown',
            label: 'API',
            position: 'left',
            items: [
              {type: 'html', value: apiLink('All packages', '')},
              ...apiPackages.map((name) => ({
                type: 'html',
                value: apiLink(name, `${name}/`),
              })),
            ],
          },
          {type: 'localeDropdown', position: 'right'},
          {href: repo, label: 'GitHub', position: 'right'},
        ],
      },
      footer: {
        style: 'light',
        links: [
          {
            title: 'Docs',
            items: [
              {label: 'Introduction', to: '/docs/intro/'},
              {label: 'Getting started', to: '/docs/getting-started/'},
              {label: 'CLI reference', to: '/docs/reference/cli/'},
            ],
          },
          {
            title: 'Project',
            items: [
              {label: 'GitHub', href: repo},
              {label: 'pub.dev', href: 'https://pub.dev/packages/trama'},
              {html: '<a class="footer__link-item" href="/api/">API reference</a>'},
            ],
          },
        ],
        copyright: 'trama is released under the BSD-3-Clause license.',
      },
      prism: {
        theme: prismThemes.github,
        darkTheme: prismThemes.dracula,
        additionalLanguages: ['dart', 'bash'],
      },
      mermaid: {theme: {light: 'neutral', dark: 'dark'}},
    }),
};

export default config;
