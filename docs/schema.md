# Entry schema

One file per package, `packages/<name>.yaml`. The directory is flat; the file name is the package name.

```yaml
name: "geom"
description: "2D geometry primitives"
repository: "https://github.com/user/geom"
license: "MIT"
keywords:
  - "geometry"
  - "math"
owners:
  - "user"
versions:
  - version: "0.2.0"
    tag: "v0.2.0"
    commit: "9b7e44c2d1f0e8a7b6c5d4e3f2a1b0c9d8e7f6a5"
    moxy: "0.5.0"
  - version: "0.1.0"
    tag: "v0.1.0"
    commit: "3f2c0a1d9e8b7c6a5f4e3d2c1b0a9f8e7d6c5b4a"
    yanked: true
```

This is the form `moxy publish` writes: every string double-quoted, lists in block style, versions newest first. Entries written by hand may use plain scalars, single quotes, comments and one-line flow lists (`keywords: [geometry, math]`); they may not use anchors, tags, block scalars (`|`, `>`) or flow collections that span lines.

## Fields

| Field | Required | Rule |
|---|---|---|
| `name` | yes | 2 to 40 lowercase letters and digits, starting with a letter; the file is `<name>.yaml`; not reserved |
| `description` | yes | one line, at most 200 bytes |
| `repository` | yes | `https://host/path`, the URL `git clone` uses: letters, digits and `.` `-` in the host, and `/` `.` `_` `~` `-` in the path, no `..`, no trailing `/`, at most 200 characters |
| `license` | yes | an SPDX expression: letters, digits, spaces and `.` `+` `-` `(` `)`, at most 64 characters (`MIT`, `Apache-2.0 OR MIT`) |
| `keywords` | no | at most 8, each 1 to 24 lowercase letters, digits and `-`, not starting with `-`, no repeats |
| `owners` | yes | 1 to 10 GitHub logins (letters, digits and single inner `-`, at most 39), no repeats ignoring case |
| `versions` | yes | at least one, newest first |

Each version:

| Field | Required | Rule |
|---|---|---|
| `version` | yes | `MAJOR.MINOR.PATCH`, optionally `-prerelease` (letters, digits, `.` and `-`); no leading zeros; unique in the entry |
| `tag` | yes | the git tag: letters, digits and `.` `_` `/` `+` `-`, not starting with `-`, `.` or `/`, no `..` or `//`, not ending in `/`, `.` or `.lock`, at most 100 characters; unique in the entry |
| `commit` | yes | the full 40-character lowercase sha the tag pointed at when published (the peeled commit for an annotated tag) |
| `moxy` | no | the oldest Moxy that builds this version, as a version |
| `yanked` | no | `true` or `false` (the default) |

Any other key is an error. Versions are ordered by semver precedence: the numbers, then a prerelease below its release, prerelease identifiers compared numerically when both are numbers and in ASCII order otherwise.

The character sets are strict on purpose: the client passes `repository` and `tag` to git through a shell, and refuses an entry outside them whatever index it came from.

## Rules between versions of an entry

CI compares a pull request with the entry on `main`:

- A version's `tag` and `commit` never change, and a version is never removed. `yanked` and `moxy` may change.
- Every new version's tag, and every version's tag if `repository` changes, must exist in the repository and point at `commit`.
- The pull request's author must be an owner of the entry on `main`, or for a new entry, listed in its `owners`.
- Removing an entry needs a maintainer.

A scheduled run looks up every version of every entry and reports tags that have moved or repositories that are gone.

## Readers

- `moxy search` and `moxy add` read entries with libyaml and skip keys they don't know, so a field added later doesn't break older clients.
- `moxy publish --check` and `check/validate.mxys` apply these rules strictly; CI runs both.
- `site/build.mxys` builds packages.moxy.codes from the same files.
