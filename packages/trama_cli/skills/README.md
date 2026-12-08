# trama skills for AI agents

Skills that teach an AI coding agent to write trama screens. Each folder
is one skill in the Agent Skills format: a `SKILL.md` with `name` and
`description` in its frontmatter, a short body, and `references/` that the
agent reads when it needs the details.

| Skill | Teaches |
|---|---|
| `trama-screens` | a screen with the DSL: state, params, expressions, widgets, contracts |
| `trama-actions` | actions, services (HTTP), navigation, named actions, errors |
| `trama-forms` | forms, validators, server errors, the JSON Schema of a form |
| `trama-lists` | lists with keys, lists loaded page by page (feeds), pull to refresh |
| `trama-hybrid` | trama and Flutter on the same page, in both directions |
| `trama-testing` | testing screens without Flutter and in the app |
| `trama-mcp` | the tools of `trama mcp`: catalog, check, export, docs |

## Install

- New project: `trama create <name> --skills` copies them into
  `.claude/skills/` of the project.
- Existing project: copy the `trama-*` folders into the folder your agent
  loads skills from (`.claude/skills/` for Claude Code).

The examples use a project named `shop` made by `trama create` with three
packages (`app/`, `contracts/`, `screens/`); every Dart block starts with
the path of its file. A screen is a class that extends `Screen`, listed in
the `screens` of the `ShopModule` (`screens/lib/shop_module.dart`); screens
and modules may live in any folder of `lib/`. In a project of one package,
`trama create` puts the contracts in `lib/trama/contracts/` and the screens
with their module in `lib/trama/screens/`, but no folder is special.

The skills match the version of `trama_cli` they come with.
