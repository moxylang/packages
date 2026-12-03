# Publishing a package

This repository is the package index for [Moxy](https://moxy.codes). Each file in `packages/` maps a package name to a git repository and pins every published version to an exact commit. `moxy add <name>` reads it, and [packages.moxy.codes](https://packages.moxy.codes) is built from it. Nothing is uploaded: your code stays in your own repository, and publishing is a pull request that adds or changes one file here.

## Before you start

- The package is a public git repository reachable over `https://` (GitHub, GitLab, Codeberg or any other host), with a `moxy.yaml` at its root.
- `moxy.yaml` has a `name`, a `version`, a one-line `description` and a `license`:

  ```yaml
  project:
    name: "geom"
    version: "0.2.0"
    description: "2D geometry primitives"
    license: "MIT"
    type: "lib"
  ```

- You have a GitHub account. The entry lists the GitHub logins that own the package; only they can change it later.
- You have a Moxy with `moxy publish --check` (`moxy publish --help` lists it). Older releases write the old JSON format; until a release has it, build moxy from [moxylang/moxy](https://github.com/moxylang/moxy) or write the entry by hand (see [the schema](docs/schema.md)).

## Publish the first version

1. **Tag the version and push the tag.** The tag is `v` and the version from `moxy.yaml`:

   ```sh
   git tag v0.2.0
   git push origin main v0.2.0
   ```

2. **Fork this repository and clone your fork** next to your package:

   ```sh
   git clone https://github.com/<you>/packages ../packages
   ```

3. **Run `moxy publish`** in your package's directory:

   ```sh
   moxy publish --index-dir ../packages --owner <you> --keywords geometry,math
   ```

   It checks `moxy.yaml`, that the working tree is clean and the tag exists, then clones the tagged commit into a temporary directory, builds it and runs its tests. If all of that passes it writes `packages/geom.yaml` in your clone of the index and prints the next commands. It never pushes anything.

4. **Commit, push and open a pull request:**

   ```sh
   cd ../packages
   git checkout -b geom-0.2.0
   git add packages/geom.yaml
   git commit -m "geom 0.2.0"
   git push origin geom-0.2.0
   ```

   Then open a pull request against `moxylang/packages`. CI checks the entry against the schema, that the repository is reachable, that the tag points at the listed commit (with `git ls-remote`), and that you are in `owners`. A maintainer merges it once CI passes, and the package's page appears on packages.moxy.codes after the next deploy.

## Publish a new version

Bump `version` in `moxy.yaml`, commit, tag and push the tag, update your fork of the index from `main`, then run the same command without `--owner` (the owners, keywords and earlier versions are kept):

```sh
moxy publish --index-dir ../packages
```

Open a pull request as before. Only an owner of the entry can do this.

## Names

- 2 to 40 characters: lowercase letters and digits, starting with a letter. No `-` or `_`: `httpclient`, not `http-client`.
- The name in `moxy.yaml`, the `name` in the entry and the file name (`packages/<name>.yaml`) are the same.
- Reserved: `moxy`, `std`, `core`, `runtime`, `test`, `tests`, `packages`, `build`, `src`, `main`, `goose`, `examples`, `lib`, `index`.
- First come, first served, within reason. A name taken to squat it, or one that impersonates another project, can be removed or reassigned by the maintainers.

## Versions

- A version is `MAJOR.MINOR.PATCH`, optionally with a prerelease: `1.4.0`, `0.3.0-rc.1`. Prereleases sort below their release, as in [semver](https://semver.org).
- Each version records its tag and the full commit the tag pointed at when it was published. `moxy add` refuses a version whose tag has since moved, so the same name and version always give the same code. Never move a published tag; publish a new version instead.
- `moxy` on a version is the oldest compiler it builds with (`moxy publish --moxy 0.5.0`). Without a version asked for, `moxy add` takes the newest one the user's compiler can build.
- Versions are listed newest first, and a published version is never removed or changed.

## Yanking

To stop new projects from picking up a broken or unsafe version, set `yanked: true` on it in a pull request:

```yaml
  - version: "0.1.0"
    tag: "v0.1.0"
    commit: "3f2c0a1d9e8b7c6a5f4e3d2c1b0a9f8e7d6c5b4a"
    yanked: true
```

`moxy add` skips a yanked version and refuses it by name, and the package's page marks it. Projects that already depend on it keep building: their `moxy.yaml` and `moxy.lock` name the repository and commit directly. A yanked version can be un-yanked the same way.

## Ownership

`owners` lists the GitHub logins that may change an entry, at most 10. CI compares the author of each pull request with the owners in the entry as it is on `main`:

- A new entry must list its author.
- Changing an existing entry (a version, keywords, the description, the owners themselves) needs an author who is already an owner. To add a co-owner or hand the package over, an owner opens the pull request.
- Removing an entry, and anything CI's ownership check can't decide (an owner who disappeared, a disputed name), goes through an issue. The maintainers can merge over a failing ownership check after reviewing it.

## Checking an entry yourself

```sh
moxy publish --check packages/geom.yaml           # the schema, offline
moxy check/validate.mxys packages/geom.yaml       # the same rules, from this repository
moxy check/validate.mxys --remote all             # and look every tag up with git ls-remote
```

The format of an entry is in [docs/schema.md](docs/schema.md). How the checks, CI and the site work is in [CONTRIBUTING.md](CONTRIBUTING.md).

## License

The index and its tooling are [MIT](LICENSE). Each package has its own license, named in its entry.
