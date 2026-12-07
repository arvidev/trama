import 'package:path/path.dart' as path;

import 'project.dart';
import 'publish.dart';
import 'sample.g.dart';

const _sdk = '^3.14.0';

/// The root `pubspec.yaml` of three packages: the pub workspace.
String workspacePubspec(Project p) =>
    '''
name: ${p.name}_workspace
publish_to: none

environment:
  sdk: $_sdk

workspace:
  - app
  - contracts
  - screens

dev_dependencies:
  # trama dev, at the root of the project.
  trama_cli: ${p.trama}
  # analysis_options.yaml includes its strict preset.
  trama_lint: ${p.trama}
''';

/// The `.gitignore` at the root of three packages (the app has its own).
const workspaceGitignore = '''
.dart_tool/
build/
''';

/// The `pubspec.yaml` of the contracts package.
String contractsPubspec(Project p) =>
    '''
name: ${p.name}_contracts
description: "The contracts of ${p.name}: what its screens may use from the app."
publish_to: none

environment:
  sdk: $_sdk

resolution: workspace

dependencies:
  trama: ${p.trama}
''';

/// The `pubspec.yaml` of the screens package.
String screensPubspec(Project p) =>
    '''
name: ${p.name}_screens
description: "The screens of ${p.name}, written with the trama DSL."
publish_to: none

environment:
  sdk: $_sdk

resolution: workspace

dependencies:
  ${p.name}_contracts:
    path: ../contracts
  trama: ${p.trama}

dev_dependencies:
  test: ^1.25.0
  trama_cli: ${p.trama}
''';

String _flutterSection(Project p) =>
    '''
flutter:
  uses-material-design: true
  assets:
    - assets/trama/${p.namespace}/
    - assets/trama/${p.namespace}/files/
''';

/// The `pubspec.yaml` of the app of three packages.
String appPubspec(Project p) =>
    '''
name: ${p.name}
description: "The Flutter app of ${p.name}."
publish_to: none
version: 0.1.0+1

environment:
  sdk: $_sdk

resolution: workspace

dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.11.1
  ${p.name}_contracts:
    path: ../contracts
${p.sample ? '  trama: ${p.trama}\n' : ''}  trama_components: ${p.trama}
  trama_flutter: ${p.trama}

dev_dependencies:
  flutter_test:
    sdk: flutter
  # trama capabilities, at the root of the app.
  trama_cli: ${p.trama}

${_flutterSection(p)}''';

/// The `pubspec.yaml` of a single package.
String singlePubspec(Project p) =>
    '''
name: ${p.name}
description: "A Flutter app whose screens are written with trama."
publish_to: none
version: 0.1.0+1

environment:
  sdk: $_sdk

dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.11.1
  trama: ${p.trama}
  trama_components: ${p.trama}
  trama_flutter: ${p.trama}

dev_dependencies:
  flutter_test:
    sdk: flutter
  test: ^1.25.0
  trama_cli: ${p.trama}
  # analysis_options.yaml includes its strict preset.
  trama_lint: ${p.trama}

${_flutterSection(p)}''';

/// The `pubspec_overrides.yaml` that takes the trama packages from
/// [packages] instead of pub.dev.
String localOverrides(String packages) {
  final buffer = StringBuffer()
    ..writeln('# The trama packages of a local clone instead of pub.dev.')
    ..writeln('dependency_overrides:');
  for (final name in [
    'trama',
    'trama_cli',
    'trama_components',
    'trama_core',
    'trama_flutter',
    'trama_lint',
  ]) {
    buffer
      ..writeln('  $name:')
      ..writeln('    path: ${_quoted(path.join(packages, name))}');
  }
  return '$buffer';
}

String _quoted(String value) => "'${value.replaceAll("'", "''")}'";

/// The `analysis_options.yaml` at the root of the project.
String rootAnalysisOptions(Project p) {
  final buffer = StringBuffer()
    ..writeln(
      p.three
          ? '# The rules of trama_lint for the app, the contracts and the '
                'screens:\n# their analysis_options.yaml include this file.'
          : '# The rules of trama_lint for the contracts, the screens and the '
                'app.',
    )
    ..writeln('include: package:trama_lint/strict.yaml');
  if (!p.three) {
    buffer
      ..writeln()
      ..writeln('analyzer:')
      ..writeln('  exclude:')
      ..writeln('    - build/**');
  }
  if (p.localPackages case final packages?) {
    buffer
      ..writeln()
      ..writeln('# The plugin of a local clone instead of pub.dev.')
      ..writeln('plugins:')
      ..writeln('  dependency_overrides:')
      ..writeln('    trama_lint:')
      ..writeln('      path: ${_quoted(path.join(packages, 'trama_lint'))}');
  }
  return '$buffer';
}

/// The `analysis_options.yaml` of the contracts and the screens.
const memberAnalysisOptions = '''
include: ../analysis_options.yaml
''';

/// The `analysis_options.yaml` of the app of three packages.
const appAnalysisOptions = '''
include: ../analysis_options.yaml

analyzer:
  exclude:
    - build/**
''';

/// The `README.md` of the project.
String readme(Project p) {
  final cdScreens = p.three ? 'cd screens\n' : '';
  final layout = p.three
      ? '''
| Folder | What it holds |
|---|---|
| `app/` | The Flutter app. `lib/trama/host.dart` builds what the screens use (`buildTrama()`); `lib/trama/badge.dart` and `lib/trama/toast.dart` do the component and the action of the contracts; `assets/trama/` holds the exported screens |
| `contracts/` | What the screens may use from the app: `lib/contracts.dart` (specs and catalog) and `lib/widgets.dart` (their DSL) |
| `screens/` | The screens, one per file in `lib/screens/`, and their tests |
'''
      : '''
| Folder | What it holds |
|---|---|
| `lib/trama/contracts/` | What the screens may use from the app: `contracts.dart` (specs and catalog) and `widgets.dart` (their DSL) |
| `lib/trama/screens/` | The screens, one per file. Like the contracts, they never import Flutter: `trama export` runs them on the Dart VM |
| `lib/trama/` | `host.dart` builds what the screens use (`buildTrama()`); `badge.dart` and `toast.dart` do the component and the action of the contracts |
| `assets/trama/` | The exported screens |
''';
  final sample = p.sample
      ? '''

The shop sample adds a catalog with a fake API, a product screen, a
checkout form with an exit guard and a Flutter page with trama fragments
(`${p.app('lib/sample/')}`).
'''
      : '';
  return '''
# ${p.name}

A Flutter app whose screens are written in Dart with
[trama](https://github.com/arvidev/trama) and exported as JSON.

${layout}$sample
## Run

At the root of the project:

```bash
dart run trama_cli:trama dev
```

It exports the screens into `${p.app('assets/trama')}`, serves them to the
app and runs `flutter run` (`r`, `R` and `q` work as usual). Arguments
after `--` go to `flutter run`, as `dart run trama_cli:trama dev -- -d
chrome`. With `dart pub global activate trama_cli`, `trama dev` is enough.

## Edit a screen

With `trama dev` running, change `${p.screen('home.dart')}` and save: the
app shows it in about a second and keeps what you typed. A screen with a
problem is not served: the terminal lists the problem, and the app keeps
the last good version under a yellow warning.

Without `trama dev` (`${p.three ? 'cd app && ' : ''}flutter run`
shows the screens of the last export), export them into the app and run it
again:

```bash
${cdScreens}dart run trama_cli:trama export --out ${p.assetsFromScreens}
```

Before a commit, check that the export is up to date and run the tests${p.three ? ' (in `screens/`)' : ''}:

```bash
dart run trama_cli:trama check --out ${p.assetsFromScreens}
${p.three ? 'dart test' : 'flutter test'}
```

## Publish

The app opens the screens of `${p.app('assets/trama')}`. To change them
without a new app version, upload that folder to a CDN and, in
`buildTrama()`, pass a `TramaSource` that reads it to `TramaDev.sourceOr`
in place of the `AssetSource`; the assets stay as `bundled`, the copy that
opens offline. Before each release,
`dart run trama_cli:trama capabilities`${p.three ? ' (in `app/`)' : ''} writes what that build
opens to `capabilities/<version>.json`; `trama export --capabilities`
then tells which screens each released version still opens.
${p.publish == null ? '' : _publishReadme(p)}''';
}

String _publishReadme(Project p) =>
    '''

`scripts/trama_publish.sh` publishes the export to ${p.publish!.label}:
the files first, `manifest.json` last, keeping the last 10 manifests.
${p.ci == Ci.none ? 'Run it after `trama export`' : 'The CI runs it on the main branch'}; its first lines list the
settings. `sh scripts/trama_publish.sh rollback` puts the previous
manifest back and `history` lists the kept ones.
''';

/// The contracts library.
String contractsFile(Project p) {
  final x = p.prefix;
  return '''
/// The contracts of ${p.name}: what its screens may use from the app
/// besides the components of trama. The screens and the app share them.
library;

import 'package:trama/trama.dart';

/// A short label, built by the app (`lib/trama/badge.dart`).
const ${x}Badge = ComponentSpec(
  '$x.badge',
  props: {'label': Prop(PropType.string, required: true)},
);

/// Shows a short message at the bottom of the screen; the app does it
/// (`lib/trama/toast.dart`).
const showToast = ActionSpec(
  '$x.toast',
  args: {'message': Prop(PropType.string, required: true)},
);

/// The backend of the app. Screens name relative paths, as
/// `Do.get(${x}Api, '/products')`; the app registers the service.
const ${x}Api = ServiceSpec('$x.api');
${p.sample ? '\n${p.fill(sampleContracts)}' : ''}
/// Everything above, for the export of the screens.
final ${x}Catalog = TramaCatalog(
  components: const [${x}Badge${p.sample ? ', ${x}Card' : ''}],
  actions: const [showToast],
${p.sample ? '  functions: const [formatMoney],\n' : ''}  services: const [${x}Api],
);
''';
}

/// The DSL of the contracts.
String widgetsFile(Project p) {
  final x = p.prefix;
  final c = p.pascal;
  return '''
/// The DSL of the contracts of ${p.name}: the `${c}Badge` widget and the
/// `toast` action${p.sample ? ', with the card and `money` of the sample' : ''}.
library;

import 'package:trama/widgets.dart';

import 'contracts.dart';

export 'contracts.dart';

/// The `$x.badge` component.
final class ${c}Badge extends StatelessWidget {
  /// A badge with [label].
  const ${c}Badge({super.key, required this.label});

  /// The text; a string or an expression.
  final Object label;

  @override
  Widget build(BuildContext context) =>
      Node(${x}Badge, key: key, props: {'label': label});
}

/// Shows [message] at the bottom of the screen.
Action toast(Object message) => Do.call(showToast, {'message': message});
${p.sample ? '\n${p.fill(sampleWidgets)}' : ''}''';
}

/// The `catalog.dart` next to the screens, which the export reads.
String catalogFile(Project p) =>
    '''
import '${p.contractsUri}/contracts.dart';

/// The contracts the export checks the screens against.
final catalog = ${p.prefix}Catalog;
''';

/// The first screen.
String homeScreen(Project p) =>
    '''
import '${p.contractsUri}/widgets.dart';
import 'package:trama/widgets.dart';

/// What the field holds; the text and the button read it.
final name = state('name', '');

/// The steps listed below, each with the `id` that keys it.
final steps = state('steps', [
  {'id': 'run', 'text': 'Run trama dev at the root of the project'},
  {'id': 'edit', 'text': 'Edit ${p.screen('home.dart')}'},
  {'id': 'save', 'text': 'Save it: the app shows the change'},
]);

final screen = Screen(
  id: '${p.namespace}/home',
  build: () => SingleChildScrollView(
    padding: const .all(24),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        TextField(
          key: const Key('name'),
          bind: name,
          decoration: const InputDecoration(labelText: 'Your name'),
        ),
        Text(
          when(name.isEmpty, 'Hello!', 'Hello, \$name!'),
          style: const TextStyle(fontSize: 24, fontWeight: .bold),
        ),
        Visibility(
          visible: name.isNotEmpty,
          child: const ${p.pascal}Badge(label: 'New here'),
        ),
        ForEach(
          steps,
          (step) => Text('\${step['text']}'),
          key: (step) => step['id'],
        ),
        FilledButton(
          key: const Key('greet'),
          onPressed: toast('Hello, \$name!'),
          child: const Text('Say hello'),
        ),
      ],
    ),
  ),
);
''';

/// The test of the first screen, without Flutter.
String homeTest(Project p) =>
    '''
import '${p.contractsUri}/contracts.dart';
import '${p.screensUri}/home.dart' as home;
import 'package:test/test.dart';
import 'package:trama/testing.dart';
import 'package:trama/trama.dart';

void main() {
  test('the button greets the name typed in the field', () async {
    final observer = RecordingObserver();
    final registry =
        (TramaRegistry<void>()
              ..action(ActionDefinition(showToast, (_) => null))
              ..observer(observer))
            .freeze();
    final session = TramaSession(
      document: TramaDocument.parse(home.screen.toJson()),
      actions: registry.actions,
      extensions: registry.extensions,
    );
    await session.start();

    session.write('name', 'Ada');
    TramaNode? button;
    session.document.root.visit((node) {
      if (node.id == 'greet') button = node;
    });
    await session.handle(button!.on['pressed']!, TramaSession.rootScope);

    final toast = observer.of<ActionStarted>().single;
    expect(toast.name, showToast.name);
    expect(toast.args, {'message': 'Hello, Ada!'});
  });
}
''';

String _app(Project p, {required String home, String imports = ''}) =>
    '''
${imports}import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

${p.sample ? "import 'sample/cart_page.dart';\n" : ''}import 'trama/host.dart';

void main() => runApp(App(trama: buildTrama()));

/// The app of ${p.name}.
class App extends StatelessWidget {
  /// The app over [trama], the composition root of `lib/trama/host.dart`.
  const App({super.key, required this.trama});

  /// What the screens use and where they come from.
  final TramaFlutter trama;

  @override
  Widget build(BuildContext context) => TramaScope(
    trama: trama,
    child: MaterialApp(title: '${p.name}', home: $home),
  );
}
''';

/// The `lib/main.dart` of the app: the first screen in a Material page.
String mainFile(Project p) => _app(
  p,
  home:
      '''
Scaffold(
        appBar: AppBar(title: const Text('${p.name}')),
        body: const SafeArea(child: TramaScreen('${p.namespace}/home')),
      ),
    ''',
);

/// The `lib/main.dart` of the app with the sample: a list of what it shows.
String sampleMain(Project p) {
  final ns = p.namespace;
  String tile(String title, String subtitle, String open) =>
      '''
        ListTile(
          title: const Text('$title'),
          subtitle: const Text('$subtitle'),
          onTap: () => unawaited($open),
        ),
''';
  return '''
${_app(p, home: 'const SamplePage()', imports: "import 'dart:async';\n\n")}
/// The first page: what the screens and the sample show.
class SamplePage extends StatelessWidget {
  /// The page.
  const SamplePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('${p.name}')),
    body: ListView(
      children: [
${tile('Home', 'State, a bound field and an action of the app', "openTramaScreen(context, '$ns/home')")}${tile('Catalog', 'A list from a fake API and a product screen', "openTramaScreen(context, '$ns/catalog')")}${tile('Checkout', 'A form with an exit guard', "openTramaScreen(context, '$ns/checkout_form')")}${tile('Hybrid cart', 'trama fragments inside a Flutter page', 'Navigator.of(context).push(CartPage.route())')}      ],
    ),
  );
}
''';
}

/// The composition root `trama capabilities` reads.
String hostFile(Project p) {
  final x = p.prefix;
  final imports = p.sample
      ? '''
import '../sample/api.dart';
import '../sample/card.dart';
import '../sample/dialogs.dart';
'''
      : '';
  final registry = p.sample
      ? '''
            ..use(${x}Widgets)
            ..component(const ComponentDefinition(${x}Badge, badge))
            ..action(const ActionDefinition(showToast, toast))
            ..function(const FunctionDefinition(formatMoney, _money))
            ..service(${x}Api, api ?? ${p.pascal}Api())
            ..serviceMiddleware(
              AuthHeader(() => 'guest'),
              service: ${x}Api.name,
            )
            ..stateMiddleware(
              PersistedState(MemoryStorage(), keys: ['checkoutDraft']),
            )'''
      : '''
            ..component(const ComponentDefinition(${x}Badge, badge))
            ..action(const ActionDefinition(showToast, toast))
            ..service(${x}Api, api ?? const _NoBackend())''';
  final tail = p.sample
      ? r'''

/// The function `money` of the screens: a number as `$12.50`.
Object? _money(List<Object?> args) {
  final value = args.isNotEmpty && args.first is num ? args.first! as num : 0;
  return '\$${value.toStringAsFixed(2)}';
}
'''
      : '''

/// `$x.api` until the app has a backend: every request fails with 503.
/// Pass your own `TramaService` to [buildTrama].
final class _NoBackend implements TramaService {
  const _NoBackend();

  @override
  Future<TramaResponse> send(TramaRequest request) async =>
      const TramaResponse(503, body: {'message': '$x.api has no backend'});
}
''';
  return '''
import 'package:material_ui/material_ui.dart';
import '${p.contractsUri}/contracts.dart';
import 'package:trama_components/material.dart';
import 'package:trama_flutter/trama_flutter.dart';

${imports}import 'badge.dart';
import 'toast.dart';

/// The composition root of the app: what the screens may use and where
/// they come from. `trama capabilities` calls it to write what this build
/// of the app opens.
///
/// The screens come from the export in `assets/trama`. Under `trama dev`
/// (a debug build), `TramaDev.sourceOr` reads them from the computer
/// instead, so a saved screen shows up in the running app; in release it
/// is the `AssetSource` itself. To change the screens without a new app
/// version, serve that folder from a CDN: pass a `TramaSource` that reads
/// it to `TramaDev.sourceOr` in place of the `AssetSource`, and keep the
/// assets as `bundled`, the copy that opens offline.
TramaFlutter buildTrama({TramaService? api}) => TramaFlutter(
  registry:
      (TramaWidgets()
            ..use(materialComponents)
$registry)
          .freeze(),
  remote: TramaDev.sourceOr(const AssetSource('assets/trama')),
  bundled: const AssetSource('assets/trama'),
${p.sample ? "  onRoute: (settings) =>\n      settings.name == '/confirm' ? confirmRoute(settings) : null,\n" : ''}  pageRoute: (page, settings) => MaterialPageRoute(
    settings: settings,
    builder: (_) => Scaffold(appBar: AppBar(), body: SafeArea(child: page)),
  ),
);
$tail''';
}

/// The builder of the badge component.
String badgeFile(Project p) =>
    '''
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// Builds the `${p.prefix}.badge` component of the screens: a Material chip
/// with its `label`.
Widget badge(TramaContext c) => Chip(label: Text(c.string('label') ?? ''));
''';

/// The toast action, done by the app.
String toastFile(Project p) =>
    '''
import 'package:material_ui/material_ui.dart';
import 'package:trama_flutter/trama_flutter.dart';

/// The `${p.prefix}.toast` action of the screens, done by the app: a snack
/// bar with its `message` over the screen that ran it.
Object? toast(ActionCall call) {
  final context = call.buildContext;
  if (context != null && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(call.string('message') ?? '')));
  }
  return null;
}
''';

/// What the step of `--require-compatible` guards, as a comment above it.
const _compatibleNote =
    'Compares against the manifest committed in the output folder, so it '
    'only guards what has already been committed as published.';

/// The steps of the generated CI, in order: the name, the folder (the
/// root when `null`), the command and a comment above it, if any.
List<(String, String?, String, String?)> _ciSteps(Project p) {
  final dir = p.three ? 'screens' : null;
  final assets = p.assetsFromScreens;
  final capabilities = p.capabilitiesFromScreens;
  return [
    ('Get the packages', null, 'flutter pub get', null),
    ('Analyze', null, 'dart analyze --fatal-warnings', null),
    ('Analyze with Flutter', null, 'flutter analyze --fatal-warnings', null),
    (
      'The exported screens match the screens',
      dir,
      'dart run trama_cli:trama check --out $assets',
      null,
    ),
    ('Test', dir, p.three ? 'dart test' : 'flutter test', null),
    (
      'Every released app version still opens its screens',
      dir,
      'files=\$(ls $capabilities/*.json 2>/dev/null | paste -sd, -)\n'
          'if [ -n "\$files" ]; then\n'
          '  dart run trama_cli:trama export --check --out $assets '
          '--capabilities "\$files" --require-compatible\n'
          'fi',
      _compatibleNote,
    ),
  ];
}

/// `.github/workflows/trama.yml`.
String githubWorkflow(Project p) {
  final buffer = StringBuffer('''
name: trama

on:
  push:
    branches: [main]
  pull_request:

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
          cache: true
''');
  for (final (name, dir, command, note) in _ciSteps(p)) {
    if (note != null) buffer.writeln('      # $note');
    buffer.writeln('      - name: $name');
    if (dir != null) buffer.writeln('        working-directory: $dir');
    if (command.contains('\n')) {
      buffer.writeln('        run: |');
      for (final line in command.split('\n')) {
        buffer.writeln('          $line');
      }
    } else {
      buffer.writeln('        run: $command');
    }
  }
  if (p.publish != null) buffer.write(githubPublishJob(p));
  return '$buffer';
}

/// `.gitlab-ci.yml`.
String gitlabCi(Project p) {
  final buffer = StringBuffer('''
trama:
  image: ghcr.io/cirruslabs/flutter:stable
  script:
''');
  for (final (name, dir, command, note) in _ciSteps(p)) {
    if (note != null) buffer.writeln('    # $note');
    buffer.writeln('    # $name');
    final script = dir == null ? command : '(cd $dir && $command)';
    if (script.contains('\n')) {
      buffer.writeln('    - |');
      for (final line in script.split('\n')) {
        buffer.writeln('      $line');
      }
    } else {
      buffer.writeln('    - $script');
    }
  }
  if (p.publish != null) buffer.write(gitlabPublishJobs(p));
  return '$buffer';
}
