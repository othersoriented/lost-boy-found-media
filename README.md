# Lost Boy Found media catalog

A web-ready, read-only catalog of Lost Boy Found albums. The production sessions and WAV masters live elsewhere; this repository contains only browser assets.

## Contract

- `catalog.json` is the stable entry point.
- Every URL in the catalog is relative to `catalog.json`.
- Each album has `cover.jpg` and a `tracks/` directory.
- Paths and IDs are lowercase, ASCII, and URL-safe.
- `artworkIsFallback: true` means a Lost Boy Found icon is standing in until album-specific art is supplied.

## Use from another website

```js
const catalogUrl = "https://OWNER.github.io/REPOSITORY/catalog.json";
const catalog = await fetch(catalogUrl).then((response) => {
  if (!response.ok) throw new Error(`Catalog request failed: ${response.status}`);
  return response.json();
});

const album = catalog.albums[0];
const track = album.tracks[0];
const audioUrl = new URL(track.audio, catalogUrl).href;
const artworkUrl = new URL(album.artwork, catalogUrl).href;
```

Point an `<audio>` element at `audioUrl`. For a GitHub Pages deployment, enable Pages from the repository's `main` branch and repository root.

For light development use, the same pattern works with a raw URL:

```js
const catalogUrl = "https://raw.githubusercontent.com/OWNER/REPOSITORY/main/catalog.json";
```

GitHub Pages is preferable to raw GitHub URLs for a public player. GitHub is still not a high-traffic audio CDN; move the media to object storage if traffic becomes substantial while keeping this JSON contract unchanged.

## Rebuild the catalog

`build-media-library.ps1` regenerates this library from the production archive into a new, empty destination:

```powershell
.\build-media-library.ps1 `
  -SourceRoot "D:\Projects\lost boy found" `
  -Destination "D:\Projects\lost-boy-found-media-next"
```

The builder never edits the production archive and refuses to overwrite an existing destination.

## Repository layout

```text
catalog.json
catalog.js
albums/
  album-id/
    cover.jpg
    tracks/
      01-track-title.mp3
```
