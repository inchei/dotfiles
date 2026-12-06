#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if ! command -v cygpath >/dev/null 2>&1; then
  echo 'Run bootstrap.sh in Git Bash; WSL setup is not configured yet.' >&2
  exit 1
fi
for tool in curl git uv; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Missing $tool" >&2; exit 1; }
done

appdata=$(cygpath -u "$APPDATA")
home=$(cygpath -u "$USERPROFILE")
programdata=$(cygpath -u "$PROGRAMDATA")

link_file() {
  source=$1 target=$2
  if [ -L "$target" ]; then
    [ "$(readlink -f "$target")" = "$(readlink -f "$source")" ] || {
      echo "Another symlink already exists: $target" >&2; exit 1;
    }
    return
  fi
  [ ! -e "$target" ] || { echo "Target already exists; back it up manually: $target" >&2; exit 1; }
  mkdir -p "$(dirname "$target")"
  MSYS=winsymlinks:nativestrict ln -s "$source" "$target"
  [ -L "$target" ] || { echo "Failed to create symlink: $target" >&2; exit 1; }
}

# Check the Rime target before downloading so existing user data is not overwritten.
rime_target=$appdata/Rime
if [ -L "$rime_target" ]; then
  [ "$(readlink -f "$rime_target")" = "$(readlink -f "$root/Rime")" ] || {
    echo "Rime is linked elsewhere: $rime_target" >&2; exit 1;
  }
elif [ -e "$rime_target" ]; then
  echo "Rime directory already contains data; back it up manually: $rime_target" >&2
  exit 1
fi

sh "$root/Rime/scripts/sync-rime-upstream.sh" all --apply
uv run "$root/Rime/scripts/generate-rime-pinyin.py" --apply
link_file "$root/Rime" "$rime_target"

link_file "$root/.gitconfig" "$home/.gitconfig"
link_file "$root/powershell/Microsoft.PowerShell_profile.ps1" "$home/Documents/WindowsPowerShell/Microsoft.PowerShell_profile.ps1"
link_file "$root/powershell/Microsoft.PowerShell_profile.ps1" "$home/Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
link_file "$root/autohotkey" "$programdata/Microsoft/Windows/Start Menu/Programs/StartUp/autohotkey"

zen_root=$appdata/zen
profile=
for ini in "$zen_root/installs.ini" "$zen_root/profiles.ini"; do
  [ -f "$ini" ] || continue
  relative=$(tr -d '\r' < "$ini" | sed -n 's/^[[:space:]]*Default=\(Profiles[\\/].*\)$/\1/p' | tail -n 1 | tr '\\' '/')
  if [ -n "$relative" ] && [ -f "$zen_root/$relative/prefs.js" ]; then
    profile=$zen_root/$relative
    break
  fi
done
if [ -z "$profile" ] && [ -d "$zen_root/Profiles" ]; then
  for prefs in "$zen_root"/Profiles/*/prefs.js; do
    [ -f "$prefs" ] && profile=$(dirname "$prefs") && break
  done
fi
[ -n "$profile" ] || { echo 'Zen profile directory not found' >&2; exit 1; }

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT HUP INT TERM
curl -fLsS --retry 3 --max-time 60 'https://raw.githubusercontent.com/yokoffing/Betterfox/main/user.js' -o "$tmp"
[ "$(wc -c < "$tmp")" -ge 1000 ] || { echo 'Incomplete Betterfox download' >&2; exit 1; }
cat "$tmp" "$root/Zen/user.part.js" > "$root/Zen/user.js"
mkdir -p "$profile/chrome"
cp "$root/Zen/user.js" "$profile/user.js"
cp "$root/Zen/chrome/userContent.css" "$root/Zen/chrome/userChrome.css" "$profile/chrome/"
echo "Zen configuration installed to $profile"
