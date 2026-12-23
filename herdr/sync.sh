#!/usr/bin/env bash
# Copy the Herdr setup between Windows and this folder.
#   ./sync.sh save       Herdr -> dotfiles (then review with git diff and commit)
#   ./sync.sh restore    dotfiles -> Herdr (never deletes anything in Herdr)
# Herdr runs on Windows, so this is a copy and not a Stow link.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
app=${HERDR_CONFIG:-/mnt/c/Users/GilnE/.config/herdr-app}

# Only the mods added on top of Herdr's own. Add new ones here.
mods=(agent-usage back-and-forward editor-links file-editor file-explorer
      git-diff git-panel hide-names new-tab-menu pane-menu powertools-settings top-bar)
files=(keys.json settings.json external-apps.json layouts/Herdr-{gil,simple}.json
       themes/vercel-dark.json themes/vercel-light.json
       fonts/GeistBolder-{Regular,Medium,SemiBold,Bold}.ttf fonts/GeistBolder-OFL.txt)

[[ -d $app/mods ]] || { echo "Herdr config not found: $app" >&2; exit 1; }
# Windows files all look executable from WSL, so permissions are not copied.
# gpui-kit.d.ts is written by Herdr into each mod.
copy=(rsync -r --checksum --no-perms --chmod=F644,D755 --exclude=gpui-kit.d.ts)

case ${1:-} in
  save)
    for m in "${mods[@]}"; do
      [[ -d $app/mods/$m ]] || { echo "missing mod: $m (remove it from the list?)" >&2; exit 1; }
    done
    mkdir -p "$here/config/mods"
    for m in "${mods[@]}"; do "${copy[@]}" --delete "$app/mods/$m/" "$here/config/mods/$m/"; done
    (cd "$app" && "${copy[@]}" --relative "${files[@]}" "$here/config/")
    git -C "$here" status --short -- . ;;
  restore)
    rsync -r --checksum "$here/config/" "$app/"
    echo "Restored to $app" ;;
  *) echo "usage: $0 save|restore" >&2; exit 2 ;;
esac
