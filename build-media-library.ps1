[CmdletBinding()]
param(
    [string]$Destination,
    [string]$SourceRoot
)

$ErrorActionPreference = 'Stop'
$sourceRoot = if ($SourceRoot) { [IO.Path]::GetFullPath($SourceRoot) } else { $PSScriptRoot }
$Destination = if ($Destination) { $Destination } else { Join-Path (Split-Path $sourceRoot -Parent) 'lost-boy-found-media' }
$artist = 'Lost Boy Found'

$albums = @(
    @{ Id='punk-rock-praise-vol-1'; Title='Punk Rock Praise, Vol. 1'; Source='lbf_punk_rock_praise_vol.1'; Pattern='^lost_boy_found_.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true },
    @{ Id='bible-songs-vol-2'; Title='Bible Songs, Vol. 2'; Source='lbf_b(ai)ble_songs_vol.2'; Pattern='^lost_boy_found_.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true },
    @{ Id='bible-songs-vol-3'; Title='Bible Songs, Vol. 3'; Source='lbf_b(ai)ble_songs_vol.3'; Pattern='^lost_boy_found_.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true },
    @{ Id='bible-songs-vol-4'; Title='Bible Songs, Vol. 4'; Source='lbf_b(ai)ble_songs_vol.4'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true },
    @{ Id='bible-songs-christmas'; Title='Bible Songs: Christmas'; Source='lbf_b(ai)ble_songs_christmas'; Pattern='^\d{2}_lost_boy_found_.*\.mp3$'; Cover='LBF_CHRISTMAS_ALBUM_ART.png'; Fallback=$false },
    @{ Id='bible-songs-passion-part-1'; Title='Bible Songs: The Passion, Part 1'; Source='lbf_b(ai)ble_songs_the_passion_pt1'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Guess the Hymn\7-10-2025\1x\Passion 1.png'; Fallback=$false },
    @{ Id='bible-songs-passion-part-2'; Title='Bible Songs: The Passion, Part 2'; Source='lbf_b(ai)ble_songs_the_passion_pt2'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Guess the Hymn\7-10-2025\1x\Passion 2.png'; Fallback=$false },
    @{ Id='bible-songs-passion-part-3'; Title='Bible Songs: The Passion, Part 3'; Source='lbf_b(ai)ble_songs_the_passion_pt3'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Guess the Hymn\7-10-2025\1x\Passion 3.png'; Fallback=$false },
    @{ Id='hymns-vol-1'; Title='Hymns, Vol. 1'; Source='lbf_hymns_vol.1'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Hymns 1.png'; Fallback=$false },
    @{ Id='hymns-vol-2'; Title='Hymns, Vol. 2'; Source='lbf_hymns_vol.2'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Hymns 2.png'; Fallback=$false },
    @{ Id='hymns-vol-3'; Title='Hymns, Vol. 3'; Source='lbf_hymns_vol.3'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Hymns 3.png'; Fallback=$false },
    @{ Id='hymns-vol-4'; Title='Hymns, Vol. 4'; Source='lbf_hymns_vol.4'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Hymns 4.png'; Fallback=$false },
    @{ Id='hymns-vol-5'; Title='Hymns, Vol. 5'; Source='lbf_hymns_vol.5'; Pattern='^\d+_lost_boy_found_.*\.mp3$'; Cover='Hymns 5.png'; Fallback=$false },
    @{ Id='hymns-vol-6'; Title='Hymns, Vol. 6'; Source='lbf_hymns_vol.6'; Pattern='.*\.mp3$'; Cover='Hymns 6.png'; Fallback=$false },
    @{ Id='hymns-vol-7'; Title='Hymns, Vol. 7'; Source='lbf_hymns_vol7'; Pattern='.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true },
    @{ Id='hymns-vol-8'; Title='Hymns, Vol. 8'; Source='lbf_hymns_8'; Pattern='.*\.mp3$'; Cover='Lost Boy Found Icon 2.png'; Fallback=$true }
)

function Get-Slug([string]$Value) {
    $normalized = $Value.Normalize([Text.NormalizationForm]::FormD)
    $ascii = -join ($normalized.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
    $ascii = $ascii -replace '[’''`]', ''
    $ascii = $ascii -replace '[^A-Za-z0-9]+', '-'
    return $ascii.Trim('-').ToLowerInvariant()
}

function Get-TrackNumber([string]$Name) {
    if ($Name -match '^(\d+)') { return [int]$Matches[1] }
    return 999
}

function Get-TrackTitle([string]$Name) {
    $title = [IO.Path]::GetFileNameWithoutExtension($Name)
    $title = $title -replace '^\d+_', ''
    $title = $title -replace '^lost_boy_found_', ''
    $title = $title -replace '_b\(ai\)ble_songs.*$', ''
    $title = $title -replace '_hymns_vol\d.*$', ''
    $title = $title -replace '(?i)lbf$', ''
    $title = $title -replace '(?i)\s*\((edit|remix|remastered)?lbf\)\s*', ' '
    $title = $title -replace '(?i)\s+final$', ''
    $title = $title -replace '(?i)\s*\((edit|remix|remastered)\)\s*', ' '
    $title = $title -replace '(?i)v\.?\s*\d+$', ''
    $title = $title -replace '(?<=\p{L})2$', ''
    $title = $title -replace '[_-]+', ' '
    $title = $title -replace '\s+', ' '
    $title = $title.Trim()
    $title = (Get-Culture).TextInfo.ToTitleCase($title.ToLowerInvariant())
    $title = $title -replace '’S\b', '’s'
    if ($title -eq 'There Rock Of Ages') { $title = 'Rock of Ages' }
    return $title
}

function Select-AlbumTracks($Album) {
    $source = Join-Path $sourceRoot $Album.Source
    $files = @(Get-ChildItem -LiteralPath $source -File -Filter '*.mp3' | Where-Object { $_.Name -match $Album.Pattern })

    if ($Album.Id -eq 'bible-songs-passion-part-1') {
        $files = @($files | Where-Object { $_.Name -ne '1_lost_boy_found_the_king_is_coming_gentle_b(ai)ble_songs_passion.mp3' })
    }
    if ($Album.Id -eq 'hymns-vol-5') {
        $files = @($files | Where-Object { $_.Name -ne '12_lost_boy_found_i_am_his_and_he_is_mine_hymns_vol5.mp3' })
    }

    return @($files | Sort-Object @{ Expression={ Get-TrackNumber $_.Name } }, Name)
}

if (Test-Path -LiteralPath $Destination) {
    throw "Destination already exists: $Destination. Remove or rename it before rebuilding."
}

New-Item -ItemType Directory -Path $Destination | Out-Null
New-Item -ItemType Directory -Path (Join-Path $Destination 'albums') | Out-Null

$catalogAlbums = @()
foreach ($album in $albums) {
    $albumDir = Join-Path $Destination (Join-Path 'albums' $album.Id)
    $tracksDir = Join-Path $albumDir 'tracks'
    New-Item -ItemType Directory -Path $tracksDir -Force | Out-Null

    $coverSource = Join-Path $sourceRoot $album.Cover
    if (-not (Test-Path -LiteralPath $coverSource)) { throw "Missing cover: $coverSource" }
    $coverDestination = Join-Path $albumDir 'cover.jpg'
    & ffmpeg -hide_banner -loglevel error -i $coverSource -vf "scale=1400:1400:force_original_aspect_ratio=decrease,pad=1400:1400:(ow-iw)/2:(oh-ih)/2" -q:v 3 $coverDestination
    if ($LASTEXITCODE -ne 0) { throw "Could not create cover for $($album.Title)" }

    $trackRecords = @()
    $position = 0
    foreach ($sourceTrack in (Select-AlbumTracks $album)) {
        $position++
        $title = Get-TrackTitle $sourceTrack.Name
        $slug = Get-Slug $title
        $fileName = '{0:d2}-{1}.mp3' -f $position, $slug
        Copy-Item -LiteralPath $sourceTrack.FullName -Destination (Join-Path $tracksDir $fileName)

        $durationText = (& ffprobe -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 $sourceTrack.FullName).Trim()
        $duration = if ($durationText) { [math]::Round([double]::Parse($durationText, [Globalization.CultureInfo]::InvariantCulture), 3) } else { $null }
        $trackRecords += [ordered]@{
            id = "$($album.Id)-$('{0:d2}' -f $position)-$slug"
            position = $position
            title = $title
            durationSeconds = $duration
            audio = "albums/$($album.Id)/tracks/$fileName"
        }
    }

    if ($trackRecords.Count -eq 0) { throw "No tracks selected for $($album.Title)" }
    $catalogAlbums += [ordered]@{
        id = $album.Id
        title = $album.Title
        artist = $artist
        artwork = "albums/$($album.Id)/cover.jpg"
        artworkIsFallback = [bool]$album.Fallback
        trackCount = $trackRecords.Count
        tracks = $trackRecords
    }
}

$catalog = [ordered]@{
    schemaVersion = 1
    artist = $artist
    albumCount = $catalogAlbums.Count
    trackCount = ($catalogAlbums | ForEach-Object { $_['trackCount'] } | Measure-Object -Sum).Sum
    albums = $catalogAlbums
}

$catalogJson = $catalog | ConvertTo-Json -Depth 8
Set-Content -LiteralPath (Join-Path $Destination 'catalog.json') -Value $catalogJson -Encoding utf8
Set-Content -LiteralPath (Join-Path $Destination 'catalog.js') -Value "export default $catalogJson;" -Encoding utf8
Set-Content -LiteralPath (Join-Path $Destination '.nojekyll') -Value '' -Encoding ascii

$readme = @'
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
'@
Set-Content -LiteralPath (Join-Path $Destination 'README.md') -Value $readme -Encoding utf8

$schema = @'
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "https://example.invalid/lost-boy-found/catalog.schema.json",
  "title": "Lost Boy Found media catalog",
  "type": "object",
  "required": ["schemaVersion", "artist", "albumCount", "trackCount", "albums"],
  "properties": {
    "schemaVersion": { "const": 1 },
    "artist": { "type": "string" },
    "albumCount": { "type": "integer", "minimum": 1 },
    "trackCount": { "type": "integer", "minimum": 1 },
    "albums": {
      "type": "array",
      "items": {
        "type": "object",
        "required": ["id", "title", "artist", "artwork", "artworkIsFallback", "trackCount", "tracks"],
        "properties": {
          "id": { "type": "string", "pattern": "^[a-z0-9]+(?:-[a-z0-9]+)*$" },
          "title": { "type": "string" },
          "artist": { "type": "string" },
          "artwork": { "type": "string" },
          "artworkIsFallback": { "type": "boolean" },
          "trackCount": { "type": "integer", "minimum": 1 },
          "tracks": {
            "type": "array",
            "items": {
              "type": "object",
              "required": ["id", "position", "title", "durationSeconds", "audio"],
              "properties": {
                "id": { "type": "string" },
                "position": { "type": "integer", "minimum": 1 },
                "title": { "type": "string" },
                "durationSeconds": { "type": ["number", "null"], "minimum": 0 },
                "audio": { "type": "string" }
              }
            }
          }
        }
      }
    }
  }
}
'@
Set-Content -LiteralPath (Join-Path $Destination 'catalog.schema.json') -Value $schema -Encoding utf8

Copy-Item -LiteralPath $PSCommandPath -Destination (Join-Path $Destination 'build-media-library.ps1')

Write-Host "Created $Destination"
Write-Host "$($catalog.albumCount) albums, $($catalog.trackCount) tracks"
