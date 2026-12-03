# Contributing

Publishing a package is in [README.md](README.md). This file is about the index's own tooling: the validator, CI and the site.

## Layout

| Path | What |
|---|---|
| `packages/<name>.yaml` | the entries ([schema](docs/schema.md)) |
| `entry/` | reading an entry (a small YAML reader) and the schema rules, shared by the validator and the site |
| `check/validate.mxys` | the validator CI runs: the schema, ownership and history against `main`, and `git ls-remote` lookups |
| `tests/` | the validator's tests: fixtures in `good/` and `bad/`, and `run.sh`, which uses local git repositories only |
| `site/` | the generator for packages.moxy.codes ([site/README.md](site/README.md)) |
| `.github/workflows/check.yml` | pull requests and pushes to `main` (the entries, the validator's tests, the site and its links), and a weekly lookup of every tag |

Everything is Moxy. The scripts need a `moxy` that has std/process and MoxyScript, and the site borrows moxy.codes' markdown renderer from a moxylang/moxy checkout beside this one, so the commands below expect:

```
moxy/       a clone of github.com/moxylang/moxy, built with `make`
packages/   this repository
```

## Commands

```sh
make test          # the validator's tests (MOXY=../moxy/build/moxy by default)
make check         # every entry against the schema, offline
make site          # site/dist
make site-check    # every internal link, fragment and asset in site/dist
```

## How CI checks a pull request

`check.yml` checks out the pull request's merge commit and, separately, the base branch. It runs `check/validate.mxys` **from the base branch's checkout** against the pull request's `packages/`, so a pull request can't change the rules it is checked by. It passes `--base` (the base checkout, for the ownership and history rules) and `--author` (the pull request's author). It also runs `moxy publish --check` on the entries when the moxy it built has it, so the client's libyaml reader and the validator's reader must agree.

A pull request that changes anything outside `packages/` gets a notice: tooling changes are reviewed by a maintainer, and the ownership rules don't cover them.

The rules live twice, in `entry/rules.mxy` here and in moxy's `src/cli/pkg/rules.mxy`. Change both together, and add a fixture under `tests/` for the new rule; `make test` runs the fixtures through both when the moxy it uses has `publish --check`.

## Maintainers

Maintainers merge pull requests once CI passes. They may merge over a failing ownership check after reviewing it (a transfer, an owner who can no longer be reached, a name taken to squat it), and they remove entries when that is the right call. Say why in the pull request.
