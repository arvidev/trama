// @ts-check

// The order of the documentation: what trama is, its architecture (the
// roles and where they live), the two boundaries every other page is
// about (trama <-> app, then trama <-> API/CDN), the API, the tools and
// short guides. The Portuguese pages (i18n/pt-BR) have the same ids, so
// both languages share this tree.

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    {
      type: 'category',
      label: 'Introduction',
      collapsed: false,
      items: ['intro', 'getting-started', 'packages'],
    },
    {
      type: 'category',
      label: 'Architecture',
      collapsed: false,
      items: [
        'architecture',
        'add-to-your-app/monolith',
        'add-to-your-app/monorepo',
        'add-to-your-app/multirepo',
      ],
    },
    {
      type: 'category',
      label: 'trama ↔ app',
      collapsed: false,
      items: [
        'integrate',
        'app/modules',
        'app/flutter-and-trama',
        'app/live-edits',
        'reference/flutter-app',
      ],
    },
    {
      type: 'category',
      label: 'trama ↔ API/CDN',
      collapsed: false,
      items: [
        'delivery/where-screens-come-from',
        'delivery/loading-and-cache',
        'guides/publishing',
        'tools/server',
        'reference/compatibility',
      ],
    },
    {
      type: 'category',
      label: 'API',
      collapsed: false,
      items: [
        'reference/screens-and-modules',
        'reference/state-and-expressions',
        'reference/props',
        'reference/actions',
        'reference/components',
        'reference/contracts',
        'reference/navigation',
        'reference/services',
        'reference/forms-and-lists',
        'reference/expressions',
        'reference/protocol',
        'reference/testing',
        'reference/stability',
        'reference/dartdoc',
      ],
    },
    {
      type: 'category',
      label: 'Tools',
      collapsed: false,
      items: [
        'tools/cli',
        'tools/lint',
        'tools/devtools',
        'tools/vscode',
        'tools/ai-agents',
      ],
    },
    {
      type: 'category',
      label: 'Guides',
      collapsed: false,
      items: [
        'guides/add-a-screen',
        'guides/add-a-component',
        'guides/add-an-action',
        'guides/add-a-service',
        'guides/build-a-form',
        'guides/load-a-list',
        'guides/debug-a-screen',
      ],
    },
  ],
};

export default sidebars;
