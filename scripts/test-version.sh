#!/usr/bin/env bash
set -euo pipefail

version_script="$(cd "$(dirname "$0")" && pwd)/version.sh"
repo=$(mktemp -d "${TMPDIR:-/tmp}/blocwerk-version-test.XXXXXX")
echo "Test repository: $repo"
cd "$repo"
git init -q
git config user.name 'Version Test'
git config user.email 'version@example.invalid'
git config commit.gpgsign false
git config tag.gpgsign false

commit() {
  git -c core.hooksPath=/dev/null commit -q --allow-empty "$@"
}

count=0
expect() {
  local expected=$1 actual
  actual=$("$version_script")
  if [[ $actual != "$expected" ]]; then
    printf '%s: expected %s, got %s\n' "$2" "$expected" "$actual" >&2
    exit 1
  fi
  count=$((count + 1))
}

commit -m 'feat!: initial commit'
expect 0.3.0 'no tag'
git tag v0.3.0
expect 0.3.0 'tag on HEAD'
commit -m 'fix: one'
commit -m 'docs: two'
expect 0.3.1 'patch once'
git tag v1.2.3-rc.1
expect 0.3.1 'ignore non-release tag'
git tag android-v9.9.9-1
expect 0.3.1 'ignore Android release tags'
commit -m 'feat(settings): new screen'
commit -m 'feat: new option'
expect 0.4.0 'minor wins once'
git tag -a v0.4.1 -m 'Release 0.4.1'
commit -m 'refactor!: change behavior'
expect 0.5.0 'breaking change before 1.0'
git tag v1.2.3
commit -m 'fix: new behavior' -m 'BREAKING CHANGE: drop the old behavior'
commit -m 'feat: something new'
commit -m 'fix: typo'
expect 2.0.0 'breaking footer wins after 1.0'
git tag v2.0.0
expect 2.0.0 'newest reachable tag on HEAD'
git checkout -q --detach v1.2.3
expect 1.2.3 'ignore unreachable tags'

printf '%s version checks passed\n' "$count"
