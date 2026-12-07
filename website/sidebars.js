// @ts-check

/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docs: [
    'intro',
    'packages',
    'getting-started',
    'integrate',
    {
      type: 'category',
      label: 'Build an app from zero',
      collapsed: false,
      link: {type: 'doc', id: 'tutorials/index'},
      items: [
        'tutorials/create-the-project',
        'tutorials/first-screen',
        'tutorials/services',
        'tutorials/forms',
        'tutorials/lists',
        'tutorials/navigation',
        'tutorials/dev-and-tests',
        'tutorials/publish',
      ],
    },
    {
      type: 'category',
      label: 'By hand, step by step',
      collapsed: false,
      link: {type: 'doc', id: 'by-hand/index'},
      items: [
        'by-hand/screen',
        'by-hand/component',
        'by-hand/action',
        'by-hand/service',
      ],
    },
    {
      type: 'category',
      label: 'Guides',
      collapsed: false,
      items: [
        'guides/dsl',
        'guides/actions',
        'guides/navigation',
        'guides/forms-and-lists',
        'guides/components',
        'guides/flutter-app',
        'guides/protocol',
        'guides/expressions',
        'guides/compatibility',
        'guides/testing',
        'guides/devtools',
        'guides/debug-a-screen',
        'guides/debugging-vscode',
        'guides/publishing',
        'guides/ai-agents',
        'guides/stability',
      ],
    },
    {
      type: 'category',
      label: 'Reference',
      collapsed: false,
      items: [
        'reference/cli',
        'reference/lint',
        'reference/components',
        'reference/api',
      ],
    },
  ],
};

export default sidebars;
