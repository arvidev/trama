// The navigation of the site: the sidebar of each part (docs, tools), in
// reading order. Every path exists in English (/<path>) and in Portuguese
// (/pt-BR/<path>); scripts/check.mjs fails when one is missing.
window.TRAMA_NAV = {
  docs: [
    {
      title: { en: '1. Start', pt: '1. Começo' },
      items: [
        { path: 'docs/', en: 'Introduction', pt: 'Introdução' },
        { path: 'docs/how-it-works/', en: 'How it works', pt: 'Como funciona' },
        { path: 'docs/packages/', en: 'Packages', pt: 'Pacotes' },
      ],
    },
    {
      title: { en: '2. First screen, local', pt: '2. Primeira tela, local' },
      items: [
        { path: 'docs/first-screen/projects/', en: 'Create the projects', pt: 'Criar os projetos' },
        { path: 'docs/first-screen/screen/', en: 'Write the screen and the module', pt: 'Escrever a tela e o módulo' },
        { path: 'docs/first-screen/export/', en: 'Export the screen', pt: 'Exportar a tela' },
        { path: 'docs/first-screen/app/', en: 'Configure the app', pt: 'Configurar o app' },
        { path: 'docs/first-screen/run/', en: 'Run and change the screen', pt: 'Rodar e mudar a tela' },
      ],
    },
    {
      title: { en: '3. Write screens', pt: '3. Escrever telas' },
      items: [
        { path: 'docs/screens/state/', en: 'State and expressions', pt: 'Estado e expressões' },
        { path: 'docs/screens/actions/', en: 'Actions and events', pt: 'Ações e eventos' },
        { path: 'docs/screens/params/', en: 'Screen parameters', pt: 'Parâmetros de tela' },
        { path: 'docs/screens/lists/', en: 'Lists', pt: 'Listas' },
        { path: 'docs/screens/forms/', en: 'Forms and validation', pt: 'Formulários e validação' },
        { path: 'docs/screens/parts/', en: 'Reusable and deferred parts', pt: 'Partes reutilizáveis e carregadas depois' },
        { path: 'docs/screens/built-in/', en: 'Built-in components and actions', pt: 'Componentes e ações prontos' },
        { path: 'docs/screens/testing/', en: 'Testing screens', pt: 'Testar telas' },
      ],
    },
    {
      title: { en: '4. Screens and app', pt: '4. Telas e app' },
      items: [
        { path: 'docs/app/navigator/', en: 'Navigation with Navigator', pt: 'Navegação com Navigator' },
        { path: 'docs/app/go-router/', en: 'Navigation with go_router', pt: 'Navegação com go_router' },
        { path: 'docs/app/dialogs/', en: 'Dialogs and sheets', pt: 'Diálogos e folhas' },
        { path: 'docs/app/contracts/', en: 'Contracts', pt: 'Contratos' },
        { path: 'docs/app/components/', en: 'A component of your own', pt: 'Componente próprio' },
        { path: 'docs/app/actions/', en: 'An action of your own', pt: 'Ação própria' },
        { path: 'docs/app/services/', en: 'Services', pt: 'Serviços' },
        { path: 'docs/app/theme/', en: 'Theme', pt: 'Tema' },
        { path: 'docs/app/shared-state/', en: 'Shared and kept state', pt: 'Estado compartilhado e persistido' },
        { path: 'docs/app/testing/', en: 'Testing in the app', pt: 'Testar no app' },
      ],
    },
    {
      title: { en: '5. Deliver from a server', pt: '5. Entregar por um servidor' },
      items: [
        { path: 'docs/delivery/remote/', en: 'From the assets to a server', pt: 'Dos assets para um servidor' },
        { path: 'docs/delivery/local/', en: 'A local server for tests', pt: 'Um servidor local para testes' },
        { path: 'docs/delivery/server/', en: 'What the server serves', pt: 'O que o servidor serve' },
        { path: 'docs/delivery/auth/', en: 'Authentication', pt: 'Autenticação' },
        { path: 'docs/delivery/versions/', en: 'Versions of the app', pt: 'Versões do app' },
        { path: 'docs/delivery/secure-infra/', en: 'A secure remote infrastructure', pt: 'Uma infra remota segura' },
        { path: 'docs/delivery/errors/', en: 'Errors and observability', pt: 'Erros e observabilidade' },
      ],
    },
    {
      title: { en: '6. Teams and repositories', pt: '6. Times e repositórios' },
      items: [
        { path: 'docs/teams/roles/', en: 'The roles', pt: 'Os papéis' },
        { path: 'docs/teams/sdui/', en: 'Splitting the screens', pt: 'Dividindo as telas' },
        { path: 'docs/teams/app/', en: 'Splitting the app', pt: 'Dividindo o app' },
        { path: 'docs/teams/combinations/', en: 'Combinations and contracts', pt: 'Combinações e contratos' },
        { path: 'docs/teams/dev/', en: 'Develop app and screens together', pt: 'Desenvolver app e telas juntos' },
        { path: 'docs/teams/ci/', en: 'CI: export, check and publish', pt: 'CI: exportar, conferir e publicar' },
      ],
    },
  ],
  tools: [
    {
      title: { en: 'Tools', pt: 'Ferramentas' },
      items: [
        { path: 'tools/', en: 'Overview', pt: 'Visão geral' },
        { path: 'tools/lint/', en: 'trama_lint', pt: 'trama_lint' },
        { path: 'tools/devtools/', en: 'DevTools tab', pt: 'Aba do DevTools' },
        { path: 'tools/vscode/', en: 'VS Code extension', pt: 'Extensão do VS Code' },
        { path: 'tools/server/', en: 'trama_server', pt: 'trama_server' },
      ],
    },
    {
      title: { en: 'CLI', pt: 'CLI' },
      items: [
        { path: 'tools/cli/create/', en: 'trama create', pt: 'trama create' },
        { path: 'tools/cli/export/', en: 'trama export', pt: 'trama export' },
        { path: 'tools/cli/check/', en: 'trama check', pt: 'trama check' },
        { path: 'tools/cli/dev/', en: 'trama dev', pt: 'trama dev' },
        { path: 'tools/cli/link/', en: 'trama link', pt: 'trama link' },
        { path: 'tools/cli/unlink/', en: 'trama unlink', pt: 'trama unlink' },
        { path: 'tools/cli/capabilities/', en: 'trama capabilities', pt: 'trama capabilities' },
        { path: 'tools/cli/server/', en: 'trama server', pt: 'trama server' },
        { path: 'tools/cli/deploy/', en: 'trama deploy', pt: 'trama deploy' },
        { path: 'tools/cli/doctor/', en: 'trama doctor', pt: 'trama doctor' },
        { path: 'tools/cli/mcp/', en: 'trama mcp', pt: 'trama mcp' },
      ],
    },
  ],
};
