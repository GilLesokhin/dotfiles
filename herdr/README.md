# Herdr

My Herdr setup on Windows, copied by `sync.sh`:

    ./sync.sh save       # Herdr -> here, then review and commit
    ./sync.sh restore    # here -> Herdr

## Where the mods come from

Apache 2.0 (see `LICENSE` and `NOTICE`).

- `top-bar`: changed copy of Herdr's `sheet-tabs` 0.1.21. Adds the Open in Zed button and a Git label.
- Everything else: [herdr-powertools](https://github.com/stefanoginella/herdr-powertools), commit a84ac5f.
  - `agent-usage`: changed, no forecast line in the sidebar (`glance.js`).
  - `file-explorer`: changed, opens WSL files in Zed (`external-apps.js`, `menu.js`).

## Font

`Geist Bolder` is [Geist](https://github.com/vercel/geist-font) with each weight relabelled one step up (Medium as Regular, and so on). SIL Open Font License, see `config/fonts/GeistBolder-OFL.txt`.
