<!-- Generated from https://trama.arvidev.com/tools/devtools/; edit the site. -->

# DevTools tab

`trama_flutter` brings a **trama** tab to Flutter DevTools: how long a screen took to open and where it came from, what ran, the state now and why a node rebuilt.

## Turning it on

- Nothing to add: it ships in `trama_flutter` ( `extension/devtools` ).
- On in debug and profile builds; `--dart-define=TRAMA_DEVTOOLS=false` turns it off. In release builds it is not compiled in: it is behind a compile-time constant.
- Run the app, open DevTools and choose the **trama** tab; the first time, DevTools asks to enable the extension of `trama_flutter` .

## The panels

|   |   |
| --- | --- |
| **Sessions** | every open screen: page, fragment or defer, its shared state group, the time to open and to draw, and the issues of its document against this app |
| **Load** | one line per load: where the manifest and the file came from, 304, the hash check, the candidate chosen and why, and the time of each stage |
| **Actions** | the steps that ran, with their arguments, results and errors |
| **State** | the state, env and params of a screen, live |
| **Tree** | the nodes of a screen, how many times each rebuilt and why |
| **Breakpoints** | pause the actions of a screen step by step |

Values follow the redaction of the app: secrets and sensitive state show as `[REDACTED]`.

## Inside the app

`TramaInspectorOverlay(child: ...)` puts a floating toggle on the screen that opens `TramaInspector`, the same information without DevTools.

Source: https://trama.arvidev.com/tools/devtools/
