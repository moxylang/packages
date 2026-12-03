#!/bin/sh
# Tests for the validator, against fixtures and local git repositories; nothing
# touches the network. https://example.com/ is mapped onto a local directory
# with git's url.<base>.insteadOf, so the remote checks run on real tags.
# usage: sh tests/run.sh [path/to/moxy]
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
MOXY=${1:-${MOXY:-$ROOT/../moxy/build/moxy}}
case $MOXY in /*) ;; *) MOXY=$PWD/$MOXY ;; esac
V="$ROOT/check/validate.mxys"

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset GITHUB_ACTIONS

fails=0
ok() { printf '  ok   %s\n' "$1"; }
bad() { printf '  FAIL %s\n' "$1"; fails=$((fails + 1)); }
expect() { # name, haystack, needle
  case $2 in *"$3"*) ok "$1" ;; *) bad "$1: wanted '$3' in:"; printf '%s\n' "$2" ;; esac
}
refuse() { # name, haystack, needle
  case $2 in *"$3"*) bad "$1: unexpected '$3'" ;; *) ok "$1" ;; esac
}

echo "schema"
OUT=$("$MOXY" "$V" "$ROOT"/tests/good/*.yaml 2>&1); RC=$?
[ $RC -eq 0 ] && ok "good entries pass" || bad "good entries pass: $OUT"
OUT=$("$MOXY" "$V" "$ROOT"/tests/bad/*.yaml 2>&1); RC=$?
[ $RC -ne 0 ] && ok "bad entries fail" || bad "bad entries fail"
expect "yaml errors name the line" "$OUT" "broken.yaml: not valid YAML: line 1"
expect "anchors are refused" "$OUT" "anchors.yaml: not valid YAML: line 2"
expect "tabs are refused" "$OUT" "tabs can't indent"
expect "a list is not an entry" "$OUT" "list.yaml: an entry must be a mapping"
expect "the file matches the name" "$OUT" "the file is renamed.yaml, but the name says other.yaml"
expect "unknown keys" "$OUT" "unknown key 'extra'"
expect "name rule" "$OUT" "name 'Bad' must be"
expect "reserved names" "$OUT" "name 'std' is reserved"
expect "https repository" "$OUT" "must be an https URL"
expect "license characters" "$OUT" "license 'MIT; rm -rf'"
expect "owners required" "$OUT" "owners must list"
expect "owners differ by case only" "$OUT" "owner 'A' is listed twice"
expect "keywords" "$OUT" "keyword 'Upper'"
expect "tag characters" "$OUT" "tag '--upload-pack=x'"
expect "full sha" "$OUT" "commit 'abc'"
expect "semver" "$OUT" "version '1.0' must be"
expect "yanked is a bool" "$OUT" "versions[1].yanked must be true or false"
expect "unique tags" "$OUT" "tag v1.0 is listed twice"
expect "newest first" "$OUT" "newest first (3.0.0 comes before 2.0.0)"
expect "summary" "$OUT" "7 entries checked"

# the client must agree, once it has --check
if "$MOXY" publish --help 2>/dev/null | grep -q -- "--check"; then
  echo "moxy publish --check agrees"
  OUT=$("$MOXY" publish --check "$ROOT/tests/good" 2>&1); RC=$?
  [ $RC -eq 0 ] && ok "the client accepts the good entries" || bad "the client accepts the good entries: $OUT"
  for f in "$ROOT"/tests/bad/*.yaml; do
    "$MOXY" publish --check "$f" >/dev/null 2>&1 && bad "the client accepts $(basename "$f")" || ok "the client refuses $(basename "$f")"
  done
else
  echo "moxy publish --check: not in this moxy, skipped"
fi

# ---- a package repository, served as https://example.com/user/geom
mkdir -p "$T/srv/user"
LIB="$T/srv/user/geom"
git init -q "$LIB" && cd "$LIB"
echo one > f && git add f && git commit -q -m one && git tag v0.1.0
C1=$(git rev-parse HEAD)
echo two > f && git commit -q -am two && git tag -a v0.2.0 -m two
C2=$(git rev-parse HEAD)
export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.file://$T/srv/.insteadOf" GIT_CONFIG_VALUE_0="https://example.com/"

entry() { # file, owners, then version lines "version tag commit"
  f=$1; o=$2; shift 2
  {
    printf 'name: "geom"\ndescription: "2D geometry"\nrepository: "https://example.com/user/geom"\nlicense: "MIT"\nkeywords: []\n'
    printf 'owners: [%s]\nversions:\n' "$o"
    for v in "$@"; do
      set -- $v
      printf '  - version: "%s"\n    tag: "%s"\n    commit: "%s"\n' "$1" "$2" "$3"
      [ $# -gt 3 ] && printf '    yanked: true\n'
    done
  } > "$f"
}

mkdir -p "$T/base/packages" "$T/head/packages"
entry "$T/base/packages/geom.yaml" "user" "0.1.0 v0.1.0 $C1"

echo "history and ownership"
entry "$T/head/packages/geom.yaml" "user" "0.2.0 v0.2.0 $C2" "0.1.0 v0.1.0 $C1"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author User 2>&1); RC=$?
[ $RC -eq 0 ] && ok "an owner adds a version (login case ignored)" || bad "an owner adds a version: $OUT"
expect "the new version is looked up" "$OUT" "1 version looked up"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author mallory 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a stranger can't change an entry" || bad "a stranger can't change an entry"
expect "ownership message" "$OUT" "mallory is not an owner of geom"
entry "$T/head/packages/geom.yaml" "mallory" "0.1.0 v0.1.0 $C1"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author mallory 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a stranger can't take an entry over by listing themselves" || bad "a stranger can't take an entry over"
entry "$T/head/packages/geom.yaml" "user" "0.1.0 v0.1.0 $C1 yanked"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -eq 0 ] && ok "an owner yanks a version" || bad "an owner yanks a version: $OUT"
expect "yanking looks nothing up" "$OUT" "0 versions looked up"
entry "$T/head/packages/geom.yaml" "user" "0.2.0 v0.2.0 $C2"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a version can't be removed" || bad "a version can't be removed"
expect "removal message" "$OUT" "version 0.1.0 was removed"
entry "$T/head/packages/geom.yaml" "user" "0.1.0 v0.1.0 $C2"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a published commit can't change" || bad "a published commit can't change"
expect "immutable message" "$OUT" "version 0.1.0 changed its tag or commit"
expect "the changed version is looked up too" "$OUT" "tag v0.1.0 points at $C1, not $C2"
rm "$T/head/packages/geom.yaml"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -ne 0 ] && ok "removing a package needs a maintainer" || bad "removing a package needs a maintainer"
expect "removed package message" "$OUT" "removing a package needs an index maintainer"

echo "new packages"
sed 's/geom/geom2/g' "$T/base/packages/geom.yaml" > "$T/head/packages/geom2.yaml"
cp "$T/base/packages/geom.yaml" "$T/head/packages/geom.yaml"
sed -i.bak 's|example.com/user/geom2|example.com/user/geom|' "$T/head/packages/geom2.yaml" && rm "$T/head/packages/geom2.yaml.bak"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author someone 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a new package must list its author" || bad "a new package must list its author"
expect "author message" "$OUT" "must list its author, someone"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -eq 0 ] && ok "a new package by an owner" || bad "a new package by an owner: $OUT"
rm "$T/head/packages/geom2.yaml"

echo "remote"
entry "$T/head/packages/geom.yaml" "user" "0.3.0 v0.3.0 $C2" "0.1.0 v0.1.0 $C1"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a missing tag fails" || bad "a missing tag fails"
expect "missing tag message" "$OUT" "has no tag v0.3.0"
entry "$T/head/packages/geom.yaml" "user" "0.2.0 v0.2.0 $C1" "0.1.0 v0.1.0 $C1"
OUT=$("$MOXY" "$V" --root "$T/head" --base "$T/base" --author user 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a tag at another commit fails" || bad "a tag at another commit fails"
expect "annotated tags are peeled" "$OUT" "tag v0.2.0 points at $C2"
entry "$T/head/packages/geom.yaml" "user" "0.2.0 v0.2.0 $C2" "0.1.0 v0.1.0 $C1"
OUT=$("$MOXY" "$V" --root "$T/head" --remote all 2>&1); RC=$?
[ $RC -eq 0 ] && ok "--remote all checks every version" || bad "--remote all: $OUT"
expect "both looked up" "$OUT" "2 versions looked up"
(cd "$LIB" && git tag -f v0.1.0 "$C2" >/dev/null)
OUT=$("$MOXY" "$V" --root "$T/head" --remote all 2>&1); RC=$?
[ $RC -ne 0 ] && ok "a moved tag is caught by the scheduled check" || bad "a moved tag is caught"
(cd "$LIB" && git tag -f v0.1.0 "$C1" >/dev/null)
sed -i.bak 's|example.com/user/geom|example.com/user/nothere|' "$T/head/packages/geom.yaml" && rm "$T/head/packages/geom.yaml.bak"
OUT=$("$MOXY" "$V" --root "$T/head" --remote all 2>&1); RC=$?
[ $RC -ne 0 ] && ok "an unreachable repository fails" || bad "an unreachable repository fails"
expect "unreachable message" "$OUT" "can't be reached"
OUT=$(GITHUB_ACTIONS=true "$MOXY" "$V" --root "$T/head" --remote all 2>/dev/null)
expect "annotations in CI" "$OUT" "::error file=packages/geom.yaml::"

echo "the empty index"
mkdir -p "$T/empty"
OUT=$("$MOXY" "$V" --root "$T/empty" 2>&1); RC=$?
[ $RC -eq 0 ] && ok "no entries is fine" || bad "no entries is fine: $OUT"

echo
if [ $fails -eq 0 ]; then echo "tests: all passed"; else echo "tests: $fails failed"; exit 1; fi
