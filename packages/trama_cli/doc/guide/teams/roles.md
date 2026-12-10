<!-- Generated from https://trama.arvidev.com/docs/teams/roles/; edit the site. -->

# The roles

When the project grows, the screens and the app split into packages, repositories and teams. These names say which part of the architecture a page talks about.

## The roles

| Role | What it is | Runs in |
| --- | --- | --- |
| **contracts** | what the screens may use from the app, in pure Dart | both sides |
| **base_sdui** | the package of screens that exports and publishes; it aggregates the micro_sdui | the export |
| **micro_sdui** | the screens of one team; it does not export: the base_sdui does | inside the export of the base_sdui |
| **base_app** | the Flutter app that starts trama: registry, sources, `TramaScope`; it aggregates the micro_module and micro_app | the store build |
| **micro_module** | a part of the app of one team that does not run alone; it opens screens and registers what it owns | inside the base_app |
| **micro_app** | a part of the app of one team that usually also runs as an app of its own | inside the base_app, or alone |

Until now every project had one base_sdui and one base_app. The micro_* roles appear when teams split the work.

## The rules

- **No app part imports a screens part in production.** base_app, micro_module and micro_app read the exported files. Only in debug, and out of git, the app may link the screens ( [Develop app and screens together](https://trama.arvidev.com/docs/teams/dev/) ).
- **Only the base_sdui exports.** It aggregates every micro_sdui, so one export, one CI and one publication cover every namespace.
- **The base_sdui takes the micro_sdui without a version** , so each export has the newest screens of every team.
- **The contracts are one package for both sides** , with a version when they live in a repository of their own.

## The example of this section

Three teams: foo owns the base_sdui and the base_app, bar has screens and a part of the app, baz has an app of its own that also runs inside the app.

```text
foo/                       one repository (monorepo)
  contracts/     contracts     foo_contracts
  screens/       base_sdui     foo_screens:   FooModule + the micro_sdui below
  bar_screens/   micro_sdui    bar_screens:   the screens of the bar team
  app/           base_app      the Flutter app
  bar_feature/   micro_module  a part of the app of the bar team
  baz_app/       micro_app     the baz team's app, also inside the app
```

## Next

[Splitting the screens](https://trama.arvidev.com/docs/teams/sdui/)

Source: https://trama.arvidev.com/docs/teams/roles/
