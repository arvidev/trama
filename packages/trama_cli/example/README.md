# trama_cli example

Install the command line and create a Flutter project whose screens are
written with trama:

```bash
dart pub global activate trama_cli
trama create shop
cd shop
```

Edit a screen and see it in the running app, keeping its state:

```bash
trama dev
```

Export the screens to JSON (a `manifest.json` per namespace plus one file
per screen, named by its hash) and check that the exported copy is up to
date:

```bash
trama export
trama check
```

Write what this build of the app opens, so a later export keeps a
candidate it can still open:

```bash
trama capabilities
```

Publish the exported screens from CI, here to
[trama_server](https://trama.arvidev.com/tools/server/):

```bash
trama create shop --ci github --publish bff
```

> The project template, CI files and publish script are a minimal,
> functional and secure starting point for initial usability tests:
> review and adapt them to your company before you rely on them.

Every command and option is in the
[tools part of the site](https://trama.arvidev.com/tools/), one page per command.
