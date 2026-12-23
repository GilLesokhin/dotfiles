# Herdr

My Herdr setup on Windows, copied by `sync.sh`:

    ./sync.sh save       # Herdr -> here, then review and commit
    ./sync.sh restore    # here -> Herdr

## Layouts

- `Herdr-gil`: my main one, with usage and the Power Tools status bar (`hide-names`, `back-and-forward`).
- `Herdr-simple`: Herdr's original with only `file-explorer`, `git-panel` and `top-bar` swapped in.

## Where the mods come from

Apache 2.0 (see `LICENSE` and `NOTICE`).

- `top-bar`: changed copy of Herdr's `sheet-tabs` 0.1.21. Adds the Open in Zed button and a Git label.
- `new-tab-menu`: changed copy of Herdr's `new-menu` 0.1.21 without Copilot (VS Code brings it). Hide more agents in its `HIDDEN` list. The + in `top-bar` opens it.
- Everything else: [herdr-powertools](https://github.com/stefanoginella/herdr-powertools), commit 8af8a82.
  - `agent-usage`: changed, no forecast line in the sidebar (`glance.js`).
  - `hide-names`: changed, no machine name in the status bar (`main.js`).
  - `file-explorer`: changed, opens WSL files in Zed (`external-apps.js`, `menu.js`).

## Font

`Geist Bolder` is [Geist](https://github.com/vercel/geist-font) with each weight relabelled one step up (Medium as Regular, and so on). SIL Open Font License, see `config/fonts/GeistBolder-OFL.txt`.
