#!/bin/sh
set -eu

usage() {
  echo "Usage: $0 [ice|kagiroi|mungyeong|clinic|all] [--apply]" >&2
  exit 2
}

scheme=${1:-all}
case $scheme in ice|kagiroi|mungyeong|clinic|all) ;; *) usage ;; esac
mode=${2:-preview}
case $mode in preview|--apply) ;; *) usage ;; esac
[ "$#" -le 2 ] || usage

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
dest=$root/Rime
[ -d "$dest" ] || { echo "Missing Rime/" >&2; exit 1; }
command -v curl >/dev/null && command -v tar >/dev/null && command -v git >/dev/null || {
  echo "Missing dependencies: curl, tar, git" >&2; exit 1;
}

# Sync only files with a known upstream owner; exclude local patches and shared configuration.
owned() {
  case "$1:$2" in
    clinic:cn_anatomy.dict.yaml) ;;
    ice:cn_dicts/*.dict.yaml|ice:en_dicts/*|ice:lua/*.lua|ice:lua/*.db|ice:lua/cold_word_drop/*.lua|ice:opencc/emoji.txt|ice:opencc/emoji.json|ice:opencc/others.txt|ice:rime_ice.schema.yaml|ice:rime_ice.dict.yaml|ice:double_pinyin.schema.yaml|ice:double_pinyin_flypy.schema.yaml|ice:melt_eng.schema.yaml|ice:melt_eng.dict.yaml|ice:radical_pinyin.schema.yaml|ice:radical_pinyin.dict.yaml|ice:symbols_v.yaml|ice:symbols_caps_v.yaml)
      case "$2" in cn_dicts/cn_anatomy.dict.yaml|cn_dicts/cn_medicine_list_tiny.dict.yaml|cn_dicts/sogou.dict.yaml|en_dicts/cn_en.dict.yaml|lua/cn_en_spacer.lua|lua/local_*|lua/*/*/*|rime_ice.dict.yaml|opencc/others.txt) return 1 ;; esac
      case "$2" in lua/*/*) case "$2" in lua/cold_word_drop/*.lua) ;; *) return 1 ;; esac ;; esac ;;
    kagiroi:kagiroi*.yaml|kagiroi:kagiroi.ico|kagiroi:lua/kagiroi/*|kagiroi:opencc/kagiroi_*)
      case "$2" in kagiroi.custom.yaml|kagiroi_custom_phrases.txt|kagiroi_pinyin.*|kagiroi_readings.*) return 1 ;; esac ;;
    mungyeong:mungyeong*.yaml|mungyeong:lua/mungyeong/*|mungyeong:opencc/mungyeong_*)
      case "$2" in mungyeong.custom.yaml|mungyeong_pinyin.*) return 1 ;; esac ;;
    *) return 1 ;;
  esac
  return 0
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
    if [ "$name" = clinic ]; then
      to="$dest/cn_dicts/$rel"
      target="Rime/cn_dicts/$rel"
      # Upstream uses CRLF; ignore line-ending-only differences.
      sed 's/\r$//' "$from" > "$tmp/clinic-anatomy"
      from="$tmp/clinic-anatomy"
    else
      to="$dest/$rel"
      target="Rime/$rel"
    fi
    if [ -L "$to" ]; then
      echo "  Skipped (symlink) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    [ -f "$to" ] && cmp -s "$from" "$to" && continue
    changed=$((changed + 1))
    if [ -e "$to" ] && ! git -C "$root" ls-files --error-unmatch -- "$target" >/dev/null 2>&1 && ! git -C "$root" check-ignore -q -- "$target"; then
      echo "  Skipped (untracked) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    # Git-ignored upstream dictionaries are no longer tracked.
    if ! git -C "$root" check-ignore -q --no-index -- "$target" && ! git -C "$root" diff --quiet HEAD -- "$target"; then
      echo "  Skipped (local changes) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    if [ -e "$to" ] && [ ! -f "$to" ]; then
      echo "  Skipped (not a file) $rel"
      blocked=$((blocked + 1))
      continue
    fi
    if [ "$mode" = --apply ]; then
      mkdir -p "$(dirname "$to")"
      cp "$from" "$to"
      echo "  Updated $rel"
    else
      echo "  Pending $rel"
    fi
  done < "$list"
}

case $scheme in ice|all) sync_one ice iDvel/rime-ice refs/heads/main ;; esac
case $scheme in kagiroi|all) sync_one kagiroi rimeinn/rime-kagiroi refs/heads/main ;; esac
case $scheme in mungyeong|all) sync_one mungyeong rimeinn/rime-mungyeong refs/heads/main ;; esac
case $scheme in clinic|all) sync_one clinic Chengxcy/rime_clinic refs/heads/master ;; esac
echo "Candidates: $changed; skipped: $blocked. $( [ "$mode" = --apply ] && echo 'Review changes and deploy.' || echo 'No files changed; use --apply to update.' )"
