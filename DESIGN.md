# DESIGN.md: Optimizzzer

The owner's brief, transcribed: accessible, minimalist, smooth and visually fast, with icons that clearly show what each thing is. It runs on Windows 10 and 11 and installs nothing.

Dial: ENERGY 1 / RHYTHM 2 / MOTION 2 (MOTION 1 and no shadows in lite mode)

Design Read: a Windows desktop utility for people tuning their own PC (from beginners to power users), in a calm, native, information-first style with spatial layering (v1.1, owner request: "Spatial and minimalism combined").

## Decisions (one line each, R-31)

| Area | Decision | Reason |
|---|---|---|
| Titles | Shippori Mincho B1 800, the Shitakoi title face, for the app name, page, section and dialog titles only. Cut to Latin letters (`Resources/titles.ttf`, 42 KB) and packed in the exe | It is what makes the app read as part of the family; the full file is 15 MB, almost all of it Japanese. |
| Typeface (everything else) | Segoe UI Variable Text (Win11), falling back to Segoe UI (Win10) | It is the system face: it reads well at small sizes, ships with Windows, and makes the app feel like part of the OS. |
| Type scale | 12 / 14 / 16 / 20 / 28, weights 400 and 600 only | There are few steps so hierarchy comes from size and weight, not from decoration. |
| Icons | Segoe Fluent Icons with Segoe MDL2 Assets as the fallback; glyphs only | The font is built into Windows, renders crisply at any DPI, and each glyph maps to the concept it labels. |
| Palette | Shitakoi family neutrals (cream in light, warm near-black in dark) plus one accent, Shitakoi red by default | The app belongs to the family (`marca-shitakoi/MARCA.md`) and must be recognisable from the inside. |
| Status colors | Amber = Moderate, red = Advanced, green = Applied. Always paired with an icon and a word. | Risk is the most important signal in an optimizer, and it is never shown by color alone. |
| Theme | Dark by default (owner's choice), with Light and System (follows Windows) one click away in Settings; both themes are fully styled | The owner wants a dark tool out of the box; neither mode is a lesser one. |
| Layout | Left navigation rail (Wizard, then Tools), content on the right, one primary action per screen at the bottom right | One focal point per screen; the same place for "next" every time builds muscle memory. |
| Layout responsive | Below 1100 px wide (or when the user collapses it) the menu shows icons only with tooltips and pages use 20 px margins; the window starts sized to the screen; sheets and dialogs keep header and buttons fixed while the middle scrolls | It must work on 1366x768 laptops and small screens without hiding the title bar or the main button. |
| Navigation rail | ≡ button left of the title; the rail animates between 232 and 56 px (160 ms, none in lite mode) and the title fades and slides; 16 px icons, the same size open or closed | Icons must never be cut off, and collapsing should feel like one motion, not a jump. |
| Header | Search, Settings, Help and game mode as 40x40 icon-only buttons at the top right, each with a tooltip and a screen-reader name | Global actions live where Windows apps put them, out of the page's way. |
| Shadows (v1.3) | Only the content surface casts a shadow; cards, sheets and toasts use fills and borders | Fewer shadows render faster on modest GPUs and the page reads cleaner. |
| Risk zone | Destructive Windows removals live on one page at the end of the menu, behind a notice accepted once | Keeping them apart from levels says clearly that they are personal choices, not optimizations. |
| Danger buttons | Delete, uninstall, clean and every action of the risk zone (also in dialogs) use `DangerButton`: outline and text in the Advanced color, with their word. Never filled with the brand red | Brand red and danger red are close, so the shape tells them apart: filled means go on, outline means careful. |
| Lists | Flat rows with dividers, not cards | Tweaks are a long, scannable list, and rows show more of them at once while scrolling faster. |
| Radius | 4 px for controls, 8 px for panels | This is the Windows 11 convention: varied, not pill-shaped. |
| Layers (Spatial) | Window background a step darker than the content surface; content floats on a 12 px card with one soft shadow; dialogs, sheets and toasts sit one level higher | Depth tells the eye where the content and the current task are, without decoration. |
| Shadow / glass / glow | One soft shadow per floating surface (content, dialog, toast), never per list row; no glass, no glow | Shadow marks elevation (R-12) and stays cheap: at most three on screen. |
| Motion | 160 ms fade plus an 8 px rise on page and overlay entry, 120 ms card lift on hover, one scale-in check at the end of an apply, smooth progress bars; no loops | Motion confirms where things come from and that an action finished; it never delays input. |
| Lite mode | Automatic when WPF has no hardware rendering, RAM is under 4 GB, it is a remote session, or Windows animations are off; can be forced on or off in Settings. It turns off every shadow and animation | The app must open and stay smooth on the slowest PC that runs Windows 10. |
| Accent presets | Shitakoi (default), Windows accent, Blue, Green, Violet, Orange; each passes AA (checked by the self-test in both themes) | People can personalise without breaking contrast. A saved `accent=System` from older versions falls back to Shitakoi. |
| Focus | A 2 px focus ring in the accent color on every control | Keyboard users must always see where they are (R-32). |
| Hit targets | Rows and buttons at least 40 px tall, with icon buttons 40x40 inside a 44 px row | These sizes are comfortable for mouse, touch and pen. |
| Identity motif | The risk marker: an icon plus a word at the start of every tweak row, repeated in the review screen and the report | It is the one element that makes this app recognisable, and it carries the main idea: know what you are changing. |
| Logo | The Shitakoi family seal: a red hanko square with the gauge drawn in line, used as the app icon (`Resources/app.ico`) and, at 24 px, next to the product name at the top of the menu (hidden with the name when the menu is collapsed; decorative for Narrator). Settings ends with the line "A Shitakoi app". The seal is never redrawn. | The owner asked for one icon per app in the Shitakoi family (Dec 2026), and for the app to look like part of it. |

## Tokens

Contrast is the lowest ratio of each text token on Bg, Surface, SurfaceRaised and SurfaceAlt (WCAG 2.x formula).

| Token | Light | Dark | Use |
|---|---|---|---|
| Bg | #F7F1E5 | #151312 | Window and navigation (the lowest layer) |
| Surface | #FFFDF8 | #1F1B19 | Floating content panel |
| SurfaceRaised | #FFFDF8 | #292421 | Dialogs, sheets, toasts (the highest layer) |
| SurfaceAlt | #F2ECDE | #2C2724 | Hover, cards, chips |
| Divider | #E5DCCB | #3A3430 | Decorative lines only |
| ControlBorder | #857D70 (3.4:1+) | #847B70 (3.5:1+) | Checkbox and input outlines (WCAG 1.4.11) |
| Fg | #1B1B1B (14.5:1+) | #F3EDE2 (12.6:1+) | Body |
| FgMuted | #5C564D (6.1:1+) | #B3AA9C (6.4:1+) | Secondary text |
| Accent (Shitakoi) | #D7263D (white text 5.0:1) | #D7263D (white text 5.0:1) | Filled buttons, checks, toggles |
| AccentText (Shitakoi) | #C41E3A (4.9:1+) | #F47272 (5.2:1+) | Links, focus ring, selected state |
| AccentSoft (Shitakoi) | #F5DDD5 | #3A2225 | Pressed cards |
| Windows accent fallback | #0063B1 | #4CC2FF | Used when the Windows accent cannot be read |
| Moderate | #8A5300 (5.3:1+) | #F2B24B (7.9:1+) | Moderate risk |
| Advanced | #B3261E (5.5:1+) | #FF8A80 (6.4:1+) | Advanced risk, errors, danger buttons |
| Success | #1E7B34 (4.5:1+) | #6CCB7F (7.3:1+) | Applied state |

## Copy

- Plain words, second person, in Spanish and English.
- No em dashes in UI text.
- No buzzwords.
- Buttons say exactly what happens: "Create restore point and apply 12 changes", not "Optimize now".
- Numbers are only shown when they were measured on this PC.
