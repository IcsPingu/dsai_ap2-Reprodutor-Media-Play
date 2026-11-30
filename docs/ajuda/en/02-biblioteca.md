# Library

## Views
At the top of the Library, choose **List**, **Artists**, **Albums** or **Genres**. The last
three show a cover grid; click a group to see its tracks, play everything or add everything to
the queue. An artist page lists their albums; a genre page lists its artists.

## Filters and sorting
The List has filters for source, platform, format, artist, album, favorites, incomplete
metadata and **minimum rating**, and sorts by title, artist, album, duration, format or rating.

## Advanced search
The search box understands fields:

| Example | Meaning |
|---|---|
| `artist:"pink floyd"` | artist contains the phrase |
| `title:=intro` | title is exactly |
| `year:1990..1999` | year in the range |
| `dur:<3:30` | shorter than 3 min 30 s |
| `plays:>=5` | played 5 times or more |
| `rating:>=4` | 4 stars or more |
| `fav:yes` / `lyrics:yes` | favorite / has lyrics |
| `source:link` / `source:radio` | only links or radios |
| `-genre:rock` | excludes rock |
| `a OR b` | either one |

Syntax errors show where the problem is.

## Ratings and favorites
Each track has 1 to 5 stars and a **Favorite** button. Ratings are used to filter, sort, search
and build smart playlists.

## Edit tags
**✏️ Edit** writes title, artist, album, album artist, year, genre, track number and cover into
the file itself. The app reads the file back to check and restores the original if anything
fails. **🏷️ Batch edit tags** changes several tracks at once (empty fields stay as they are) and
can also apply one rating to all of them.

## Links and radios
In **📁 Import Audio** you can save links to services (Spotify, YouTube, Deezer…) and online
radios. Links open in the service; radios play in a separate player.

## Enrich with MusicBrainz
In **Enrich metadata (MusicBrainz)**, select a track and authorize the lookup. Only the
title, artist and identifiers are sent; never audio, local paths, passwords or tokens.
The search is optional and uses at most three attempts, a one-request-per-second limit
and a 24-hour cache per account.

Pick the recording and the release: album, year and cover follow the chosen release.
The cover is fetched only when you check **Include release cover**. Every field shows
its current and proposed value; check only the ones you want to apply. The app verifies
local file writes and records a revision. For external links, only library metadata changes.

**Metadata revisions** lets you undo an applied revision. If the file or metadata changed
afterwards, undo is refused so a newer edit is not overwritten. Revisions and cache are
private to the account, bounded and removable; deleting a revision ends undo without
changing the current library. Network failures are shown without modifying the library.
