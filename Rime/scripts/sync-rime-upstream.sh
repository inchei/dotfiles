#!/bin/sh
set -eu

usage() {
  echo "Usage: $0 [frost|kagiroi|mungyeong|clinic|all] [--apply]" >&2
  exit 2
}

scheme=${1:-all}
case $scheme in frost|kagiroi|mungyeong|clinic|all) ;; *) usage ;; esac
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
    kagiroi:kagiroi*.yaml|kagiroi:kagiroi.ico|kagiroi:lua/kagiroi/*|kagiroi:opencc/kagiroi_*)
      case "$2" in kagiroi.custom.yaml|kagiroi_custom_phrases.txt|kagiroi_pinyin.*|kagiroi_readings.*) return 1 ;; esac ;;
    mungyeong:mungyeong*.yaml|mungyeong:lua/mungyeong/*|mungyeong:opencc/mungyeong_*)
      case "$2" in mungyeong.custom.yaml|mungyeong_pinyin.*) return 1 ;; esac ;;
    frost:cn_dicts/*.dict.yaml|frost:cn_dicts_cell/*.dict.yaml|frost:en_dicts/*.dict.yaml|frost:melt_eng.dict.yaml|frost:radical_pinyin.dict.yaml|frost:symbols_v.yaml|frost:opencc/emoji.json|frost:opencc/emoji.txt|frost:rime_frost.schema.yaml|frost:rime_frost_aux.dict.yaml|frost:zh-moqi.gram|frost:rime_frost_aux.schema.yaml|frost:melt_eng.schema.yaml|frost:radical_pinyin.schema.yaml|frost:melt_eng_algebra.yaml|frost:melt_eng_algebra_common.yaml|frost:radical_pinyin_algebra.yaml|frost:lua/aux_code/moqi_aux_code.txt|frost:lua/aux_lookup_filter.lua|frost:lua/calculator.lua|frost:lua/date_translator.lua|frost:lua/force_gc.lua|frost:lua/is_in_user_dict.lua|frost:lua/lunar.lua|frost:lua/number_translator.lua|frost:lua/pin_cand_filter.lua|frost:lua/reduce_english_filter.lua|frost:lua/select_character.lua|frost:lua/unicode.lua|frost:lua/v_filter.lua|frost:opencc/chinese_english.*|frost:opencc/martian.*|frost:opencc/moqi_chaifen.*|frost:opencc/moqi_chaifen_all.*) ;;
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
    if [ "$name" = frost ]; then
      case "$rel" in cn_dicts/*) rel=cn_dicts_frost/${rel#cn_dicts/} ;; esac
    fi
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

case $scheme in frost|all) sync_one frost gaboolic/rime-frost refs/heads/master ;; esac
case $scheme in kagiroi|all) sync_one kagiroi rimeinn/rime-kagiroi refs/heads/main ;; esac
case $scheme in mungyeong|all) sync_one mungyeong rimeinn/rime-mungyeong refs/heads/main ;; esac
case $scheme in clinic|all) sync_one clinic Chengxcy/rime_clinic refs/heads/master ;; esac
echo "Candidates: $changed; skipped: $blocked. $( [ "$mode" = --apply ] && echo 'Review changes and deploy.' || echo 'No files changed; use --apply to update.' )"
