#!/bin/sh
set -eu

usage() {
  echo "Usage: $0 [frost|kagiroi|mungyeong|all] [--apply]" >&2
  exit 2
}

scheme=${1:-all}
case $scheme in frost|kagiroi|mungyeong|all) ;; *) usage ;; esac
mode=${2:-preview}
case $mode in preview|--apply) ;; *) usage ;; esac
[ "$#" -le 2 ] || usage

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
dest=$root/Rime
[ -d "$dest" ] || { echo "Missing Rime/" >&2; exit 1; }
refs=$dest/scripts/.env
[ -f "$refs" ] || { echo "Missing $refs" >&2; exit 1; }
. "$refs"
for ref in "$FROST_REF" "$KAGIROI_REF" "$MUNGYEONG_REF"; do
  case $ref in *[!0-9a-f]*|'') echo "Invalid upstream ref in $refs" >&2; exit 1 ;; esac
  [ "${#ref}" -eq 40 ] || { echo "Invalid upstream ref in $refs" >&2; exit 1; }
done
command -v curl >/dev/null && command -v tar >/dev/null && command -v git >/dev/null || {
  echo "Missing dependencies: curl, tar, git" >&2; exit 1;
}

# Sync deployable upstream files by default. Keep local patches, shared files,
# and repository development assets out of Rime/.
owned() {
  case "$2" in
    .github/*|.*|LICENSE|README*|Makefile|pyproject.toml|uv.lock|recipe.yaml|\
    tests/*|tools/*|misc/*|scripts/*|others/*|default.yaml|key_bindings.yaml|\
    *.custom.yaml|custom_phrase.txt|user.yaml|installation.yaml|\
    cn_dicts/cn_anatomy.dict.yaml|cn_dicts/cn_medicine_list_tiny.dict.yaml|\
    kagiroi_custom_phrases.txt|kagiroi_pinyin.*|kagiroi_readings.*|\
    mungyeong_pinyin.*|rime_frost.dict.yaml) return 1 ;;
  esac
  # punctuation.yaml is shared; 文鏡 owns the copy in Rime/.
  case "$1:$2" in frost:punctuation.yaml|kagiroi:punctuation.yaml) return 1 ;; esac
  case "$2" in
    *.yaml|*.txt|*.gram|*.ico|*.lua|*.json|*.ocd2|*.def|*.csv) return 0 ;;
    *) return 1 ;;
  esac
}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
changed=0
blocked=0

sync_one() {
  name=$1 repo=$2 ref=$3
  archive="$tmp/$name.tar.gz"
  source="$tmp/$name"
  mkdir -p "$source"
  echo "Downloading $repo ($ref)"
  curl -fLsS --retry 3 "https://codeload.github.com/$repo/tar.gz/$ref" -o "$archive"
  tar -xzf "$archive" --strip-components=1 -C "$source"
  echo "[$name]"
  list="$tmp/$name-files"
  (cd "$source" && find . -type f -print | LC_ALL=C sort) > "$list"
  while IFS= read -r item; do
    rel=${item#./}
    owned "$name" "$rel" || continue
    from="$source/$rel"
    to="$dest/$rel"
    target="Rime/$rel"
    if [ -L "$to" ]; then
      echo "  Skipped (symlink) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    [ -f "$to" ] && cmp -s "$from" "$to" && continue
    changed=$((changed + 1))
    if [ -e "$to" ] && [ ! -f "$to" ]; then
      echo "  Skipped (not a file) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    if [ "$mode" = --apply ]; then
      if [ -e "$to" ]; then
        if [ ! -t 0 ]; then
          echo "  Skipped (non-interactive; would overwrite) $rel"
          blocked=$((blocked + 1))
          continue
        fi
        printf '  Overwrite %s from %s? [y/N] ' "$target" "$name"
        IFS= read -r answer || answer=
        case "$answer" in y|Y) ;; *) echo "  Skipped $rel"; blocked=$((blocked + 1)); continue ;; esac
      fi
      mkdir -p "$(dirname "$to")"
      cp "$from" "$to"
      echo "  Updated $rel"
    else
      echo "  Pending $rel"
    fi
  done < "$list"
}

case $scheme in frost|all) sync_one frost gaboolic/rime-frost "$FROST_REF" ;; esac
case $scheme in kagiroi|all) sync_one kagiroi rimeinn/rime-kagiroi "$KAGIROI_REF" ;; esac
case $scheme in mungyeong|all) sync_one mungyeong rimeinn/rime-mungyeong "$MUNGYEONG_REF" ;; esac
echo "Candidates: $changed; skipped: $blocked. $( [ "$mode" = --apply ] && echo 'Review changes and deploy.' || echo 'No files changed; use --apply to update.' )"
