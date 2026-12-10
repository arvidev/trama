<!-- Generated from https://trama.arvidev.com/docs/teams/combinations/; edit the site. -->

# Combinations and contracts

The app and the screens split independently: a monolith app may have its screens in a monorepo, a multirepo app may have its screens in one repository. Say which side you mean: the app or the sdui.

## Some combinations

| App | SDUI | How it looks |
| --- | --- | --- |
| monolith | monolith | one package: screens in `lib/screens/`, contracts in `lib/contracts/` (section 2, quick) |
| monolith | monorepo | the app is one package; screens, micro_sdui and contracts are packages next to it, by path (section 2, good practices) |
| monorepo | monorepo | every part is a package of one repository, by path |
| multirepo | monorepo | the app and its parts in several repositories; the screens in one; the contracts in a repository of their own, with tags |
| multirepo | multirepo | each team has its repositories on both sides; the base_sdui takes the micro_sdui by branch, the contracts by tag |

## Where the contracts live

Both sides must use the same contracts: what a screen exports as required is checked against what the app registered. So:

- in one repository, the contracts are a folder or a package both sides take by path;
- across repositories, the contracts have a repository of their own, and both sides depend on the same tag; a change is a new tag, taken by the app first.

## Capabilities travel from the app to the screens

The CI of the screens needs the `capabilities/*.json` of every released app ([Versions of the app](https://trama.arvidev.com/docs/delivery/versions/)). In one repository it reads them from the folder of the app; across repositories, each app release commits its file to the repository of the screens.

## Next

[Develop app and screens together](https://trama.arvidev.com/docs/teams/dev/)

Source: https://trama.arvidev.com/docs/teams/combinations/
