#!/usr/bin/env bash
# Print the release version for HEAD using the nearest reachable release tag.
set -euo pipefail
export LC_ALL=C
git rev-parse --git-dir >/dev/null

component='(0|[1-9][0-9]*)'
release_tag="^v$component\.$component\.$component$"
describe=(--tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*')
while tag=$(git describe "${describe[@]}" HEAD 2>/dev/null); do
  if [[ $tag =~ $release_tag ]]; then
    break
  fi
  describe+=(--exclude "$tag")
done

if [[ -z $tag ]]; then
  echo 0.3.0
  exit
fi

IFS=. read -r major minor patch <<< "${tag#v}"
breaking_subject='^[[:alpha:]][[:alnum:]_-]*(\([^)]*\))?!:'
breaking_line='^BREAKING[ -]CHANGE:'
feature_subject='^feat(\([^)]*\))?:'

git log -z --format='%s%n%b' "$tag..HEAD" | {
  bump=0
  while IFS= read -r -d '' message; do
    subject=${message%%$'\n'*}
    if [[ $subject =~ $breaking_subject ]] || grep -Eq "$breaking_line" <<< "$message"; then
      bump=3
    elif [[ $subject =~ $feature_subject && $bump -lt 2 ]]; then
      bump=2
    elif [[ $bump -eq 0 ]]; then
      bump=1
    fi
  done

  case "$bump" in
    3)
      if [[ $major -eq 0 ]]; then
        printf '0.%s.0\n' "$((minor + 1))"
      else
        printf '%s.0.0\n' "$((major + 1))"
      fi
      ;;
    2) printf '%s.%s.0\n' "$major" "$((minor + 1))" ;;
    1) printf '%s.%s.%s\n' "$major" "$minor" "$((patch + 1))" ;;
    0) printf '%s\n' "${tag#v}" ;;
  esac
}
