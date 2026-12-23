# Memizer design

How Memizer looks and behaves, and why. It follows the house style of the
[EscapeBranch](https://github.com/escapebranch) apps, so that they read as
one family. The values live in
[`lib/core/theme/app_theme.dart`](lib/core/theme/app_theme.dart); the rules
for using them in code are in [CLAUDE.md](CLAUDE.md#ui-rules).

## 1. Philosophy

**Monochrome, rounded and quiet.** Memizer holds other people's pictures,
and those are loud enough. The app steps back: black, white and greys, so
the only colour on screen is the collection.

- **Monochrome base.** Black and white are the primary colours. Depth comes
  from tone and opacity, not hue: a surface is a slightly different grey, a
  tint is the ink at 8%.
- **Dense but breathable.** A lot fits on a screen (a grid of memes, a list
  of tags with counts) with even spacing around it.
- **Soft geometry.** Everything is rounded, nothing casts a shadow, and
  borders are a single quiet line.

## 2. Typography

One typeface: **Uncut Sans**, bundled with the app, in weights 300 to 700.

| Role | Size | Weight | Spacing |
| --- | --- | --- | --- |
| Display (onboarding, totals) | 28–40 | 700 | tight, −0.8 to −1.6 |
| Headline (page titles) | 18–22 | 600 | slightly tight |
| Body | 12–16 | 400, 500 for row titles | none |
| Label (captions, chips, tabs) | 10–13 | 600–700 | wide, upper-case |

- Headlines are heavy and tight; labels are heavy and wide. The contrast
  between the two is most of the hierarchy.
- Labels are upper-cased in the widget, never in the data.
- Sentence case for everything else.

## 3. Colour

| Token | Light | Dark | Used for |
| --- | --- | --- | --- |
| `canvasWhite` | `#FFFFFF` | `#09090B` | the page |
| `surfaceSubtle` | `#FAFAFA` | `#0F0F11` | cards, groups, inputs, chips |
| `surfaceMuted` | `#F4F4F5` | `#18181B` | media placeholders, tracks |
| `borderHairline` | `#E4E4E7` | `#27272A` | every border and divider |
| `borderStrong` | `#D4D4D8` | `#3F3F46` | emphasis, disabled marks |
| `textMuted` | `#71717A` | `#A1A1AA` | captions, values |
| `textSecondary` | `#52525B` | `#D4D4D8` | icons, secondary text |
| `starkPrimary` | `#09090B` | `#FAFAFA` | ink: text, solid buttons, selection |

Token names describe the light theme and flip in dark. There is no accent
colour: selection and emphasis invert to solid ink. Red appears only for
errors.

## 4. Shape

| Radius | Value | Used for |
| --- | --- | --- |
| `xs` | 6 | checkboxes |
| `sm` | 8 | badges, tooltips |
| `base` | 12 | grid tiles |
| `md` | 16 | inputs, sound pads, snackbars, menus |
| `lg` | 20 | groups of rows, the import button |
| `xl` | 24 | cards, dialogs, sheets, the open meme |
| pill | full | buttons, chips, tags, the tab indicator |

- **Surfaces** are a soft fill with a one-pixel border and no elevation.
- **Buttons** are pills: solid ink for the main action, outlined for the
  rest.
- **Grids** have 8 px gaps, so each rounded tile reads as its own object.

## 5. Components

- **Rows and groups.** A screen is a few captioned groups of rows. A row is
  an icon, a title, at most one short subtitle, then a value, a switch or a
  chevron.
- **Chips.** Upper-case pills; the selected one inverts.
- **Bottom bar.** Four tabs; the selected tab's icon sits in a faint pill.
- **Sticker tiles.** The sticker whole on a muted square; a small ink pill
  with the waveform marks one that has a sound.
- **Sound pads.** Rounded squares that invert to solid ink while playing.
- **The dock.** On a meme's page, the ways to send it are one row of round
  icon buttons with one-word captions; the main one is solid ink.

## 6. Icons

![The icon set, in light and dark](docs/icons.png)

Memizer has its own icons, drawn for it in code
(`lib/core/widgets/duo_icon.dart`), so that they share one hand.

- **Two tones of one colour.** An outline in full ink, and one shape filled
  with the same ink at 20%. No second colour.
- **One line.** 1.7 on a 24 grid, round ends and corners, to sit with the
  rounded surfaces.
- **Plain metaphors.** A grid for the vault, a folder for a board, a
  waveform for a sound. "Not" is a stroke through: no backup is a struck
  cloud, no tags a struck label.
- **Icons before words.** An icon carries the meaning and the label
  confirms it in a word; the sentence lives in the tooltip. One icon per
  row at most.

## 7. Motion and feedback

- Short and functional: 200 ms eases for selection and paging. No ripples,
  no decorative animation.
- State changes are shown by inversion (a playing pad, a selected chip),
  which also survives a screenshot.
- Every list has an explicit empty state: an icon, a title, and one line
  only when the next step is not obvious.

## 8. The mark

An **M** and a full stop, drawn from five shapes
(`lib/core/widgets/logo_mark.dart`). It is always a single flat colour, the
ink of whatever it sits on, and is never outlined, tilted or given effects.

## 9. Website and pictures

The website (`memizer-web`) uses the same typeface and greys on the darker
graphite of the other EscapeBranch sites, with their steel blue as its one
accent. Screenshots and the banner are generated from the app
([CONTRIBUTING.md](CONTRIBUTING.md#screenshots-and-the-banner)); regenerate
them whenever the look changes.
