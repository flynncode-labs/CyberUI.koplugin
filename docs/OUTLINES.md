# Outlines

What a thing is decides which of its corners are cut and how deep. Code names a role, never a corner; the roles are in [`cyberui/ui/outline.lua`](../cyberui/ui/outline.lua).

| Role | Corners cut | Depth | For |
|---|---|---|---|
| `action` | top right, bottom left | `cut` | A button that does something: main, outlined, in the warning look, or an icon alone |
| `back` | top left | `cut` | The way back in a screen's header, the only shape that points left |
| `card` | top right | `cut` | A piece of content: a cover, a collection, a highlight, a shard, a font, a release, a diagnostics panel, the date |
| `tile` | top right | `cut_small` | A small one, one of several: a number, a filter, a choice in a sheet, a launcher button, a tag, a small cover |
| `frame` | top left, bottom right | `cut` | What holds the rest: a dialog, the masthead, the ID card |
| `frame_small` | top left, bottom right | `cut_small` | The same around something small: the face, a notice, the HUD bar, the letters of a held key |
| `square` | none | | Parts that join up, grids, keys and fields |

- There are two depths, `cut` (12) and `cut_small` (8), in `themes/cyberdeck.lua`. Every cut is at 45 degrees, and outlines are `stroke` thick.
- A state changes the fill, line or stripes, never the outline: selected, pressed and disabled keep the shape and the size.
- Line, fill, shadow and press share one edge, so a press inverts the whole outline and nothing beside it.
- What is under a cut corner stays as it was. `Paint.keepCorners` does that for painting that knows only whole boxes.

## Using it

- `Button`: the variant brings its role. Pass `outline = "tile"` only when a button is something else than its look says, such as a counter or a choice in the warning look.
- `Panel`: `outline = "card"` on a `box` (the default shape) or a `header`. Without it a panel is square.
- Anything else that draws itself: a `cuts()` method returning `Outline.of(role)`, which also gives the shape to the shadow and to the press.
- `tests/lint.lua` fails on corners or cut sizes chosen by hand.

## Square on purpose

- Segmented controls, steppers, switches and checkboxes; the bottom tab bar; KOReader's settings tabs.
- Calendars, heat maps, charts, progress segments, colour swatches.
- Text fields, the search field among them, and boxed values in dialogs.
- Keyboard keys. Only the enter key is an `action`.
- What is docked to an edge of the screen: the input panel and the menu.

## Other exceptions

- **Brackets** mark a labelled region of a screen that is not a card: ACTIVE_FILE, TOP_GIG, HOW_GIGS_WORK, release notes. A radio choice in the menu has them too, to differ from a checkbox. Buttons no longer use them.
- **Rails** (a bar on one side) mark the two columns under the active book and a list's current row.
- **Bought looks** (ID card frames, flairs, jack-in cards) are artwork with edges of their own. A card wearing a bought frame leaves its edge to it.
- **Drawings**: the mainboard, the SolarUI and CyberUI switch, the finish mark on the payout bar.
- **Text buttons** without a box: Edit info and More in a book's details, the layer keys, breadcrumbs.

## Coverage

Source: every use of `Panel`, `Button`, `Cover` and of the outline functions in `Paint` was read. "Seen" was looked at on a screenshot at Apollo's size (1272 × 1696, no colour); the others are built from the same widgets.

| Screen | Roles | Checked |
|---|---|---|
| Home, masthead, date, launcher | frame, frame_small, card, tile, action | Seen, night too |
| Library: grid, list, folder, select, menu | card, tile, action, frame | Seen |
| Search and its keyboard, three layers, put away | square, tile, action | Seen |
| Book details, More, Edit info, annotations | card, tile, action, frame | Seen |
| Collections, delete question | card, action, frame | Seen, night too |
| Series | card | Source (the same cards) |
| Telemetry: Log, Stats, Streaks, Calendar, Goal | tile, card, action, square | Seen |
| System: Look, Home, Speed, About | tile, action, square | Seen |
| System: Covers, Fonts, Gigs | action, square | Source |
| Diagnostics | card, action | Seen, night too |
| Gigs, Shop | action, frame | Seen without open gigs; the buying dialog in source |
| Top bar editor, HUD and Compact bars | tile, frame_small, action | Seen |
| Launcher editor, one button, icons, targets | action, tile | Seen, launcher at night too |
| Fonts, colour picker, updates, file picker | card, action, square | Seen; release cards in source |
| Operator ID, photo sheet, long list, notice | frame, tile, action, frame_small | Seen, ID card at night too |
| Shards, Trash, Dialogs, photo crop, shard on home | card, action | Source |
| KOReader menu, tiles, the Deck | tile, action, square | Menu seen; the Deck in source |
| KOReader dialogs: message, question, buttons, input, keyboard | frame, action, tile, square | Seen |
| KOReader dialogs: dictionary, frontlight, network, sort, pickers, book status, highlight, text viewer, QR | frame, action, tile, card | Source |
| Jack-in cards, Ink Away | frame, frame_small | Ticket seen at night; the rest in source. Ink Away draws its own app |

The pictures come from `tests/e2e/corners.lua`, which also writes the box of every element, so two versions can be compared with `diff`. Before and after: [issue-14](issue-14).
