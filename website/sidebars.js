// @ts-check

// The order of the documentation: what trama is, its packages, its tools,
// the API, how to add it to an app you already have (step by step, then
// by architecture: monolith, monorepo, multirepo), then short guides.
// The Portuguese pages (i18n/pt-BR) have the same ids, so both languages
// share this tree.

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    {
      type: 'category',
      label: 'Introduction',
      collapsed: false,
      items: ['intro', 'getting-started'],
    },
    'packages',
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
        'tools/server',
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
        'reference/flutter-app',
        'reference/expressions',
        'reference/protocol',
        'reference/compatibility',
        'reference/testing',
        'reference/stability',
        'reference/dartdoc',
      ],
    },
    {
      type: 'category',
      label: 'Add to your app',
      collapsed: false,
      items: [
        'integrate',
        'add-to-your-app/monolith',
        'add-to-your-app/monorepo',
        'add-to-your-app/multirepo',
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
        'guides/publishing',
      ],
    },
  ],
};

export default sidebars;
