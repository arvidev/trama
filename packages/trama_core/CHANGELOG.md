## 0.0.2

New: actions that run at the same time.

- `Do.parallel([a, b])` (`{"do": "parallel", "branches": [[...], [...]]}`) starts every branch at once and goes on when all of them have ended. The results of the branches (`into:`) are visible after the group, not in the other branches. A branch that fails without `onError` lets the others end; then the group fails with the first failure, and the results of the failed branch are `null`.
- `Do.unawaited(a)` (`{"do": "unawaited", "steps": [...]}`) starts `a` and goes on right away. Its `onError` and `whenComplete` run with the background work; a failure without `onError` is reported and does not stop the sequence. It is cancelled when the session is disposed, not by a `restart` of the event.
- `ParallelStep` and `UnawaitedStep` in the protocol model, `ActionStep.nested` and `ActionStep.leaves`; `parallel` and `unawaited` join `Protocol.controlActions` and the JSON schema.
- Validation: `return-in-parallel` and `return-in-unawaited`; the results of a `parallel` are known after it, those of an `unawaited` only inside it.

Breaking: the last `Object?` parameters of the value classes are typed, and the untyped constructors are gone.

- `TextStyle`: `fontSize`, `letterSpacing` and `height` are `double?`, `fontFamily` a `String?`. `BorderRadius.circular` and `.only`, the `width` of `BorderSide` and `Border.all`, the `blurRadius` and `spreadRadius` of `BoxShadow` are `double?`. The texts of `InputDecoration` (`labelText`, `hintText`, `helperText`, `errorText`, `prefixText`, `suffixText`, `counterText`) are texts (`String?`: a constant, an interpolation or `expr.asText`, as `errorText: when(...).asText`), `filled` and `isDense` are `bool?`. To bind a whole value, `X.of(expr)` as before.
- The public `X.dynamic(Expr<Object?>)` constructors of every value class are removed (`Color.dynamic`, `EdgeInsets.dynamic`, `TextStyle.dynamic`, `ShapeBorder.dynamic`, `ByState.dynamic`...): `X.of(Expr<X>)` replaces them, and the readers use it. New `TextInputFormatter.of`.
- `ValueReader.wires` takes the `X.of` constructor (`X Function(Expr<X>)`), as `wire`.
- New `DateTimeRange(start:, end:)` (two `Value<String>` days, with `.of`), written as `{"start": ..., "end": ...}`.
- `Value.value` of a decoded node gives the value class itself (`Color`, `ShapeBorder`...) for a prop read as a value class, a number as a `double`, and throws a `StateError` for JSON with no Dart value of the type (the map by state of a `Value<Color>`), which builders read with `s.raw`; it used to give `null`.
- The wire format does not change.

Breaking: value classes for the styles and configuration objects of Flutter, and `ByState`.

- New `ByState<T>`, a value by widget state, as Flutter's `WidgetStateProperty`: `ByState({.selected: a}, orElse: b)` and `ByState.all(x)`, keyed by the new `WidgetState` enum (`hovered`, `focused`, `pressed`, `selected`, `disabled`, `error`: the states the builders resolve). It is a member of `Value<T>`, so a `Value<Color>` takes `Color(...)`, a `Ref<Color>` or `.byState({...}, orElse: ...)` (the new `Value.byState`); a configuration prop that Flutter takes as a `WidgetStateProperty` is typed `ByState<T>?`. It writes the map by state of the protocol (`{"default": b, "selected": a}`), and `.all` the value itself.
- New value classes with the names and constructors of Flutter, each writing the JSON the builders already read: `ShapeBorder` (`RoundedRectangleBorder`, `StadiumBorder`, `CircleBorder`, `ContinuousRectangleBorder`, `BeveledRectangleBorder`), `BoxConstraints`, `IconThemeData`, `Shadow`, `Offset`, `Size`, `AnimationStyle` (with `AnimationStyle.noAnimation`), `ChipAnimationStyle`, `StrutStyle`, `TextHeightBehavior`, `ButtonStyle` and `MenuStyle` (their state fields are `ByState`), `InputDecorationTheme` with `InputBorder` (`OutlineInputBorder`, `UnderlineInputBorder`, `InputBorder.none`), `SliverGridDelegateWithFixedCrossAxisCount`, `SliverGridDelegateWithMaxCrossAxisExtent`, `ScrollCacheExtent`, `SystemUiOverlayStyle` and the text input formatters (`FilteringTextInputFormatter`, `LengthLimitingTextInputFormatter`). New enums `TextLeadingDistribution`, `FloatingLabelBehavior` and `VisualDensity`; `MaterialTapTargetSize`, `IconAlignment` and `Brightness` move here from `package:trama` (still exported by `package:trama/widgets.dart`).
- New reads of `ValueReaders`: `r.byState<T>`, `r.shape`, `r.constraints`, `r.iconTheme`, `r.animationStyle`, `r.strutStyle`, `r.textHeightBehavior`, `r.buttonStyle`, `r.gridDelegate`, `r.scrollCacheExtent`, and `r.wires` for a configuration list of value classes.

Breaking: the expressions and the actions of the DSL are typed; no parameter takes `Object` or `Object?`.

- `ref.set(value)` (now the `RefSet` extension) takes a `Value<T>` of the type of the `Ref<T>`; `Do.set<T>(Ref<T>, Value<T>)`. A constant is `.literal(x)` (`count.set(count + const .literal(1))`, `query.set(const .literal(''))`).
- `a.eq(b)` and `a.neq(b)` (the `ExprOps` extension) take a `Value<T?>` of the type of `a`; new `a.isNull` and `a.isNotNull`. `a.orElse(b)` (`NullableExpr`) takes a `Value<T>` and gives an `Expr<T>`. `and`/`or` take a `Value<bool?>`.
- Number operators take a `Value<num?>`; `IntExpr` keeps integers (`count + .literal(1)` is an `Expr<int>`), `DoubleExpr` gives doubles. `StringExpr.+` takes a `Value<String?>`, `contains` a `Value<String>`. `ListExpr` callbacks return a `Value` (`where((t) => t['done'].cast())`), `append` takes a `Value<E>`, `removeAt` a `Value<int>`.
- `expr['key']` takes a text key; new `expr.at(Value<Object?> key)` for an index or a computed key (`rows.at(.literal(0))`).
- `when<R>(Value<bool?>, Value<R>, Value<R>)`, `Value.when(Value<bool?>, ...)`, `If(Value<bool?>)`, `Do.when(Value<bool?>)`. `maxOf`/`minOf` take `Value<num?>`, `invoke` a `List<Value<Object?>>`, `concat` a `List<String>`, `DocFunction.call` up to six `Value<Object?>`.
- `Do.fetch`/`get`/`post`/`put`/`patch`/`delete` and `fetch(...)` take the path as a text (`'/orders/$id'`, or `path.asText`), `body` as a `Value<Object?>`, `query` and `headers` as `Map<String, Value<Object?>>`.
- `Do.push`, `pushReplacement`, `pushAndRemoveUntil`, `popAndPush` take a `ScreenTarget`: a `Screen` of the package, or `.id('shop/picker')` (new, a text: constant, interpolated or `expr.asText`). `Do.popUntil` and the `...AndRemoveUntil` take a `RouteMatch` (`const .first()`, `.named('/home')`; a trama screen is `.named(HomeScreen().id)`). Route names are texts; `params`, `arguments`, `result`, `Do.pop`, `Do.maybePop`, `Do.returns`, `Do.emit`, `Do.run`, `Do.method` and `feed(args:)` take `Value<Object?>` (`{'id': item['id'], 'page': const .literal(1)}`). `Do.showGeneralDialog` takes `barrierDismissible` as `bool?` and `barrierLabel` as `String?`.
- `ForEach(key:)` and `feed(key:)` return a `Value<Object?>`.
- `NodeWriter.config` and `ArgsWriter.config` are generic (`config<T extends Object>(name, T? value)`). `ValueReader.wire` takes the `X.of` constructor (`X Function(Expr<X>)`); the readers use `X.of`.
- The functions that stand for a lambda of a decoded node return `Never`, so a prop typed `Value<bool?> Function(Expr<String> day)` decodes; the locals given to a lambda or a template while generating are `Expr<Never>`.
- Removed the transitional API: `LegacyValue`, `NodeWriter.legacy`, `ArgsWriter.legacy`.

Breaking: `ActionDefinition` leaves the public API of an open screen.

- `TramaSession(actions:)` and `RegistrySnapshot.actions` are a `TramaActions` (new: names, `contains`, `spec(name)`); renderers build one with `tramaActions(definitions)` of `package:trama_core/renderer.dart`. `ActionInvocation.definition` is gone (use `name` and `spec`), and its constructor is internal: middlewares receive invocations.

Validation: an expression in a configuration prop is reported.

- `Prop.config` (derived from the `r.config` reads of `fromJson`, not part of the JSON form) marks configuration. A document written by hand that puts an expression in one (which the device would read as `null`) gets a `prop-type` error (`arg-type` for an action argument).

Breaking: typed props. No parameter of the DSL takes `Object`, no constructor casts.

- `Value<T>` is a sealed class instead of an extension type over `Object`. Its members are `Expr<T>` (states, params and every expression pass as they are: `Checkbox(value: accepted)`), the value classes of the DSL (each one is the `Value` of itself, so a `Value<Color>` takes `Color(0xFF2E7D32)`) and `Value.literal(x)`. `Value.when(condition, then:, orElse:)` and `Value.match(key, {...}, orElse:)` compile to the conditional of the expression language; the JSON is the same as `when(...)` wrote. `value.value` stays for action handlers.
- Each prop is of one of three kinds: variable (`Value<T>`, read with `r.value`/`r.require`/`r.boolean`..., written with `w.value`), text (`String`: a constant, `'Total $count'` or `expr.asText`, read with `r.text`/`r.requireText`, written with `w.text`) and configuration (the plain type, read with `r.config.integer`/`boolean`/`enumValue`/`value<T>`/`numbers`/`maps`/`texts`, written with `w.config`, which rejects an expression). New `ValueReader.text`, `ValueReader.plain`, `ConfigReader`, `NodeWriter.text`/`config`, `ArgsWriter.text`/`config`. `NodeWriter.value` and `ArgsWriter.value` take a `Value<Object?>?`.
- New `Expr.asText`: an expression as the whole of a text prop, written as the expression itself (`{"$": "name"}`, as `Text(name)` wrote); `'$name'` stays an interpolation.
- Every value class of the DSL (`Color`, `EdgeInsets`, `TextStyle`, `Alignment`, `BorderRadius`, `IconData`, the enums of the DSL...) has `X.of(Expr<X>)` to bind it to the state.
- `Visibility.visible` is a `Value<bool>` (`.literal(true)` keeps the child at generation), `Screen.canPop` a `Value<bool>?`, `Defer.source` a text (`String`) and `Defer.params` a `Map<String, Value<Object?>>`.
- The wire format does not change: exports, goldens and fixtures are byte for byte the same.

Breaking: screens are classes and modules list them.

- `Screen` is an abstract class. The id goes to its constructor (`HomeScreen() : super('shop/home')`, an invalid id still throws `AuthorException`), `build()` is abstract, and the other options are getters with the old defaults: `params`, `extraState` (the old `state:`; the name `state` would hide the `state(...)` function inside the class), `shared`, `onInit`, `on`, `canPop` and `onPopRequest`. They are checked by `toJson()`, with the same `AuthorException`s. Handles become `late final` fields; a field can not be named `id`. `Do.push` and `Do.popUntil` take an instance, as `Do.push(ProductScreen(), params: {...})`.
- New `TramaModule` (authoring library, pure Dart): the `namespace`, the `catalog` (empty by default), the `validators` and the `screens` of one namespace. It replaces the `final catalog` and `final validators` of `lib/catalog.dart`.
- The export plans one module at a time: `ExportPlanner(module, base:, declared:, package:).plan(...)`, one `<out>/<namespace>/` folder per module. `runExport(args, modules, declared: [...])` takes the modules and the classes `trama export` found in `lib/` (`DeclaredClass.screen`, `DeclaredClass.module`), which give the `source` of each screen and feed `unlistedScreens`. `ScreenEntry` is gone. New helpers `moduleCatalog` and `packageCatalog`.
- New diagnostic codes `unlisted-screen` (a screen class no module lists), `duplicate-namespace` and `no-screens`; `namespace` now reports an invalid namespace or an id outside the namespace of its module; `load` reports a module whose `namespace` or `screens` threw.
- `--previous` applies to the module of the namespace of the manifest; `--schema`, `--describe` and `--validate` use the catalogs of every module.
- The source map points the screen at the line of its constructor.
- `TramaValidator` moved to the domain layer (same libraries export it); `package:trama_core/widgets.dart` exports it too.
- The registry typedef `TramaModule<B>` is now `RegistryModule<B>` (`registry.use(module)` is unchanged).
- `package:trama_core/testing.dart` adds `TestModule`, a module made of the screens it is given.

Breaking: one way to write a component or an app action, a class pair; icons by code point.

- A component is a `TramaWidget` (its `fromJson` is the contract, `specOf` derives the `ComponentSpec`) plus the builder of the renderer; a registry that does not render declares it with `registry.declare(X.fromJson)`. An app action is a `TramaAction` plus a `TramaActionHandler`, registered with `registry.handler(Y.fromJson, handler)`; screens write the action class itself.
- Removed from the DSL: `Node(spec, props: ...)`, `HostAction`, `Do.call` and `Do.present`; `BuilderTemplate` and `ExprTemplate` are internal. `Defer`, `HostSlot` and `BuilderChild` are `TramaWidget`s.
- `ComponentDefinition`, `ActionDefinition`, the `ActionHandler` typedef and `registry.component`/`registry.action` (now the `RegistryDefinitions` extension) moved to `package:trama_core/renderer.dart`, for renderers; `presentAction(spec, type)` is replaced by `PresentHandler(type)`, the handler of the `show*` actions of a design system. `ComponentSpec`, `ActionSpec` and `Prop` stay as the model derived from the classes (validation, schema, `--describe`, capabilities).
- `NodeWriter.template` and `NodeReader.template` take `child: true` for the builders of Flutter that get the child they wrap (the `frameBuilder` and `loadingBuilder` of an image). New reader `r.icon(name)`.
- Icons travel as the fields of Flutter's `IconData`: `PropType.icon` is a map `{codePoint, fontFamily, fontPackage, matchTextDirection}` (a name is a `prop-type` error), and the DSL `IconData` takes the code point (`IconData(0xe5d5, fontFamily: 'MaterialIcons')`). `IconSet`, `registry.icons`, `RegistrySnapshot.icons`, `TramaCatalog.icons`, the `icons` of `--describe` and the `unknown-icon` warning are gone.

## 0.0.1

First public release.

- The engine of trama in pure Dart: parses the manifest and the screens, evaluates expressions, keeps screen state and runs actions (navigation, requests, forms and validation).
- Manifest cache with ETag, capability negotiation and component versions.
- Hooks for observers and debuggers, used by the DevTools agent.
