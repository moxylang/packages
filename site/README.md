# site

The source of packages.moxy.codes: a home page that lists and searches every
package, a page per package, the publishing guide (`README.md`) and the schema
(`docs/schema.md`), and a 404. Static HTML, one stylesheet, one small script,
no fonts, no analytics, nothing loaded from another origin. It reads as a
sibling of moxy.codes and ui.moxy.codes: the same tokens, type, code panels
and highlighter.

## Build

```sh
make site                                    # from the repository root
../moxy/build/moxy site/build.mxys [outdir]  # the same; the default outdir is site/dist
../moxy/build/moxy site/build.mxys --root ../other   # the entries of another checkout
```

The generator is a MoxyScript. It reads the entries with `entry/` (the
validator's reader) and stops if any entry is invalid. It includes the markdown
renderer, the code highlighter, the code panel and the PNG writer from
moxy.codes' generator in a moxylang/moxy checkout beside this repository
(`../moxy/site`, see `sibling.mxy`). The stylesheets are copies, in `style/`.

An empty index builds: the home page says there are no packages yet and links
to the publishing guide.

`site/dist` is self-contained: every URL in it is root-relative or points at
another origin by its full address.

| URL | File |
|---|---|
| `/` | `index.html`, every package, searched in the browser |
| `/packages/<name>` | `packages/<name>.html` |
| `/publish`, `/schema` | `publish.html`, `schema.html` |
| `/index.json` | the packages as data: name, description, newest version, repository, license |
| `/assets/*` | CSS, JS and PNGs with a content hash in the name |

A package's README is linked, not copied: the page links to the repository at
the newest version's tag (GitHub, GitLab and Codeberg), or to the repository.
Fetching every package's README would make the build depend on the network and
put other people's markdown on this origin.

## Check

```sh
../moxy/build/moxy site/check/serve.mxys [port]  # dist/ on http://127.0.0.1:4175
../moxy/build/moxy site/check/links.mxys         # every internal link, fragment and asset
```

Both resolve URLs with moxy's `site/check/resolve.mxy`, which maps a path to a
file the way the moxy.codes Caddy block does: the file, its `index.html`, or
the path with `.html` added, and `404.html` for anything else.

## Serving

Serve `site/dist` as static files from the domain root with the same rules as
moxy.codes: `try_files {path} {path}/ {path}.html`, `404.html` for missing
pages, `/assets/*` cached forever, and pages and `/index.json` revalidated on
each request. Rebuild after every merge to `main`. The pages carry their own
Content-Security-Policy in a meta tag.

## Layout

| Path | What |
|---|---|
| `build.mxys` | entry point |
| `config.mxy` | paths and URLs |
| `sibling.mxy` | what comes from `../moxy/site` |
| `layout/` | the document shell, header and footer |
| `home/` | the home page and its package list |
| `pkg/` | a package's page |
| `pages/` | README.md and docs/schema.md as pages |
| `pixel/` | the "moxy pkg" wordmark and favicon, in moxy.codes' pixel font |
| `assets/` | fingerprinted CSS, JS and PNGs under `/assets/` |
| `util/` | writing files |
| `client/site.js` | the theme switch, the 404 page's path, the search |
| `style/` | the stylesheet, concatenated in the order `assets/index.mxy` lists |
| `check/` | the local server and the link checker |
