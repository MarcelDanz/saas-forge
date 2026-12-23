# Asset list

`lore/design/ASSETS.md` lists each file that the user must deliver. `ux-designer` writes it. The user delivers the files.

```markdown
# Assets

| ID | Path | Format | Size | Status |
|---|---|---|---|---|
| A1 | apps/web/static/assets/hero-dashboard.webp | webp | 2400x1500 (16:10) | requested |

## A1: hero-dashboard
Page: pages/web/home.html (hero)
Description: the product dashboard with real data.
Art direction: subject, mood, light, composition, and any text on the image. Name what the picture must show and what it must not show.
```

## Rules

1. Status: `requested`, `delivered`, or `stand-in`. A stand-in is a library photo (credit it on the page) that holds the slot until the real file arrives.
2. Use one file name pattern: `<slot>-<subject>.<ext>`. Use lowercase and hyphens. Use `webp` for photos, `svg` for icons and logos, `png` for screenshots.
3. Give the exact size and the aspect ratio. Give a 2x size for photos.
4. Each row has a description and an art direction. A row without them is wrong.
5. Never ask for an asset that the design does not use.
6. The user may deliver an asset in a different format. `svelte-dev` converts it and reports the change.
