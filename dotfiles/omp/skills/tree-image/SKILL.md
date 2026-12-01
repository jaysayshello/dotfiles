---
name: tree-image
description: Render a directory tree (repo layout, proposed folder structure, monorepo map) as a dark terminal-window PNG with an ASCII tree, aligned `#` comments and NEW/moved/changed/removed tags. Use when the user asks to "show the layout as an image", wants a picture of a folder structure, or shares a screenshot of a tree in this style.
---

# tree-image

Produces a PNG like a macOS terminal window: three grey dots, a centred title, an ASCII tree (`|--`, `` `-- ``,
`|`) in DejaVu Sans Mono, tree glyphs grey, names white, comments aligned in one column, optional coloured tags.
Rendered at 2x by headless Chromium, so it stays sharp when zoomed.

## Steps

1. Write the tree as plain text, one row per line (see the format). Put the file in a temp dir, not the repo.
2. Run:
   ```bash
   python3 skill://tree-image/render.py /tmp/tree.txt <out>.png --title "<repo>: <what it shows>"
   ```
   `--column N` fixes the comment column (default: the longest prefix plus name, plus 4).
3. `read` the PNG to check it (alignment, nothing cut off), then show it to the user with
   `<img src="<out>.png" alt="...">` and say where it is saved. Save next to the work it illustrates
   (e.g. the project's notes folder), not in /tmp.

## Tree format

```
repo/
|-- apps/                     # Deployables
|   |-- api/                  # All HTTP routes
|   `-- claims-file-php/
|       `-- codec/            # PHP codec, from reference/ohip-codec [moved]
|-- deploy/                   # How the system builds and runs [new]
|   `-- images/
|-- old-thing/                [removed]
`-- README.md
```

- Prefix: `|`, `` ` ``, `-` and spaces. Use `|-- ` for a child with later siblings, `` `-- `` for the last
  child, and `|   ` / `    ` to continue the parent's column. Keep the tree correct.
- `# comment` (optional): what the entry is or why it is there; short, no trailing period.
- Trailing tag (optional): `[new]` green NEW, `[moved]` amber, `[changed]` blue, `[removed]` red. For moved
  entries, name the source in the comment ("from reference/...").
- Several siblings with nothing to say may share one row (`crypto/  domain/  jobs/`) to keep the image short.
- Aim for at most about 60 rows and 110 characters per row; go one level shallower rather than taller.

## Requirements

Node with `@playwright/test` and its Chromium. Set `PLAYWRIGHT_DIR` to a directory whose `node_modules` has it
(default `~/Projects/ubika-billing-ts/e2e`). On the agents host the script picks up `~/.local/ubk/fonts` and
`~/.local/ubk/chromelibs` itself; elsewhere set `TREE_IMAGE_FONT` to a monospace `.ttf` if DejaVu Sans Mono is
missing.
