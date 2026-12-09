// @ts-check

// The documentation is a path: each section needs only the ones before
// it. First what trama is and a project that runs, then how to write
// screens, how to put them in an app, how to deliver them without a store
// release and how to split the work between teams. Recipes, tools and
// reference pages come last: they are for looking things up.
//
// The Portuguese pages (i18n/pt-BR) have the same ids, so both languages
// share this tree. The ids of the pages do not follow the sections: they
// are kept so published links keep working.

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    {
      type: 'category',
      label: '1. Start here',
      collapsed: false,
      items: ['intro', 'getting-started', 'concepts'],
    },
    {
      type: 'category',
      label: '2. Write screens',
      collapsed: false,
      items: [
        'reference/screens-and-modules',
        'reference/state-and-expressions',
        'reference/actions',
        'reference/navigation',
        'reference/services',
        'reference/forms-and-lists',
        'reference/components',
        'reference/contracts',
        'reference/testing',
      ],
    },
    {
      type: 'category',
      label: '3. Put it in your app',
      collapsed: false,
      items: [
        'integrate',
        'app/routing',
        'app/flutter-and-trama',
        'app/live-edits',
        'reference/flutter-app',
      ],
    },
    {
      type: 'category',
      label: '4. Deliver the screens',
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
      label: '5. Grow with teams',
      collapsed: false,
      items: [
        'architecture',
        'add-to-your-app/monolith',
        'add-to-your-app/monorepo',
        'add-to-your-app/multirepo',
        'app/modules',
      ],
    },
    {
      type: 'category',
      label: 'Recipes',
      collapsed: true,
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
    {
      type: 'category',
      label: 'Tools',
      collapsed: true,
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
      label: 'Reference',
      collapsed: true,
      items: [
        'packages',
        'reference/props',
        'reference/expressions',
        'reference/protocol',
        'reference/stability',
        'reference/dartdoc',
      ],
    },
  ],
};

export default sidebars;
