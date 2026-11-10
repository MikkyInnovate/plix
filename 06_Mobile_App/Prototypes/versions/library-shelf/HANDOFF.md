# Library bookshelf: handoff (2026-11-09)

http://localhost:10012/f/06_Mobile_App/Prototypes/versions/library-shelf/index.html
Files: `index.html/css/js` (review page), `screen.html/css/js` (phone, `?v=a|b|c|d`, `?state=empty`), `assets/stickers/`. Nothing live changed. Always opens on A. Picks POST to `/api/feedback` as `library-shelf: <A|B|C|D> · <name>`.

## The versions
- **A Spines (top pick):** upright spines, code up the spine, packed. Width = real page count. Shelf names sit on the ledge.
- **B Covers:** face-out covers with the sticker; the page-edge block widens with page count. Books of 9 pages or fewer stand as spines between covers.
- **C Pulled forward:** the last-touched course stands forward as a big cover with Add pages under it; others lean; notes of 12 pages or fewer lie flat.
- **D Folders:** each course is a colour folder, stacked and overlapping, with its real latest page rising out; the folder deepens with pages. Shared, Bookmarks and Downloads are sideways rows of small folders. Your own folders are grey; opening one shows the S11 folder page in this style.

## Kept from today's Library
Search (live, repacks the shelves), sort (Last updated, Name, Size) and New folder, folders (box files in A to C, grey folders in D), My courses, Shared with me with its new count and Requests, Bookmarks (renamed from Saved, per the coordinator), Downloads with phone storage, removed items, per-document status (glyph on the book; words and Retry under the shelf and in the hold sheet), Scan and Import PDF when empty.
Tap opens with the pull. Hold (or right-click) shows full name, pages, status and actions. Saved, Shared and Downloads actions in that sheet are stand-ins (snackbar), as are Scan, Add pages, Rename and Delete.

## Motion
Two springs drive one stand-in book (pull and turn, then open), so a tap mid-flight retargets from current position and velocity. Neighbours close the gap on their own spring. Reduced motion is a 150 ms linear cross-fade. Add pages is shown once on the review page: MTH 101 gains 12 pages (a bigger jump than one class so it is visible).

## Needs a token or a DS decision (nothing added to tokens)
- `library-book.width-per-page` (1.2 dp per page, floor `space-8`, cap 96), page-edge width (0.4 dp per page, floor 4, cap 32) and folder depth (0.7 dp per page). All in `screen.js`.
- Springs for books: borrowed `nav-lens-trail`, `nav-scan-fall` and `nav-lens-lead`, which the DS says are nav only. Request `library-book-pull`, `-open`, `-settle` if one ships.
- Book, cover, box and folder sizes are sums of space tokens. A book or folder component would need its own sizes.
- Page-level repoints: `--plix-progress-indicator` to inverse-surface (near-black meter, as n036). Near-black pills are local (`.btn-ink`); the DS filled button is Orchid.
- `assets/stickers/` are copies of 05b art with the Orchid sticker shadow removed (and the Orchid scan corners on `s10-empty-library` set to ink), to keep Orchid off the books as briefed. BIO 101 uses `microbiology` (no biology art), Hostel form uses `study-materials`. Assumed.

## Checked
Lint clean (it reads the HTML and CSS only, not the JS). 0 console errors. Spine contrast: coral 6.59, butter 13.26, teal 7.43, cocoa 8.97, aqua 11.55, sky 12.01, sand 9.79, apricot 8.99; ink-muted on the box file 4.88. Spine type is at least 14 dp and the thinnest book (2 pages) is 26 dp wide. Tested tap, back, mid-flight reverse, hold, add pages, search, sort, folder open and back, reduced motion, and picks with fetch stubbed.

## Not done
Light theme only; dark mode and 1.3x text not checked; worst-case data (long titles, 300 pages) not run; loading and offline states not built. Book colours are assigned by subject, a new convention (all your maths is coral).

## Credits
D is inspired by two screenshots from Mikky ("folder page, just an inspo"), source unknown: stacked tabbed subject cards, and a grid of folders with a sheet peeking out. Ideas only, nothing copied.
