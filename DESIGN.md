# The Maison design language (Build 109)

The art direction for **Become The Richest Guest**. The Figma file "BECOME THE RICHEST GUEST -
Display Screens" holds the same tokens as variables and styles (page 1: Foundations & Components;
page 2: Screens). The game's own implementation is `src/client/UI/Theme.luau`, `Root.luau` and
`src/shared/Brand.luau`.

## Principles

- Obsidian glass, ivory type, champagne as the mark of quality. Gold is an accent, never the room.
- One primary (champagne) key per screen. Everything else is obsidian lacquer.
- A room's jewel is a hint: the glass's top corner, the edge, the small capitals, a selection ring.
- Luxury is in spacing, contrast, light and motion, not in decoration. Do not overdo effects.

## Colour

| Token | Hex | Use |
|---|---|---|
| obsidian | `#0A0B0E` | deepest glass |
| onyx | `#121419` | glass |
| charcoal | `#1A1D24` | raised surfaces, cards |
| graphite | `#262A33` | lacquer keys |
| slate | `#3A3F4A` | quiet rules |
| smoke | `#9AA1AD` | secondary text |
| parchment | `#D9CFBE` | warm secondary text |
| ivory | `#F4EEE3` | primary text |
| champagne | `#D8BC84` | accents, rings, prices |
| champagne-light | `#F2E2B8` | highlights, indicator |
| brushed-gold | `#B8924E` | foot of the champagne key |
| deep-gold | `#6E5225` | shadows in metal |
| emerald / sapphire / ruby / amethyst / aquamarine / rose | `#2F8F6B` `#3F66B8` `#A5293F` `#7B4CA8` `#2E8F9C` `#C47A8D` | one per room |
| success / warning / error | `#63C08E` `#E2A64D` `#E0606F` | states |

## Type

Panel titles: Playfair Display (or Gotham Heavy capitals, by the guest's Lettering setting).
Everything read or pressed: Gotham SSm (Montserrat in Figma). Scale: 13 · 14 · 16 · 18 · 20 ·
24 · 28 · 34 · 40. Small capitals tracked wide. Running text never in capitals.

## Shape and space

4-point grid. Panels pad 24 at the sides, 22 top and bottom. Corners: 6 chip, 12 key, 16 card,
18 panel, full for pills and the close key. Keys are 44 tall.

## Motion

| Moment | Time | Easing |
|---|---|---|
| Key press | 110 ms to 0.96 | Quad out |
| Key release | 260 ms | Back out |
| Hover sweep | 550 ms | Quad in-out |
| Tab indicator | 240 ms | Quint out |
| Panel open | 300 ms, from 24 px lower, with a sheen | Quad / spring |
| Panel close | 200 ms to 0.9 | Quad in |
| Prompt in | 240 ms from 0.94 | Back out |
| Key success / error | 1.1 s / 1.6 s, then back | — |

Every movement respects the guest's Movement setting (Still turns the decorative ones off).

### Build 110 motion

| Moment | Timing | How |
|---|---|---|
| Panel cards cascade | 340 ms each, 35 ms apart (first 24) | `Flourish.cascade`: scale 0.88 → 1, Back out |
| Card hover lift | 160 ms in, 200 ms out | scale 1.035, edge to champagne-light, one light sweep |
| Acquired | halo 420 ms, dome 500 ms Back, words 400 ms rising 12 px, 5 s stay | `UI/Acquired`, only after the server confirms |
| Number gain | count toward the server's figure, swell 1.14 → 1 in 420 ms | `GiltBar` (Gilt and Gems) |
| Toast timer | linear, the toast's own seconds | champagne hairline along the foot |

## Components and states

Keys: idle, hover, pressed, selected, loading, success, error, disabled (`Theme.keyState`).
Tabs: idle, hover, selected (with the gliding indicator). Close key: idle, hover, pressed.
Prompts: idle, holding (light along the foot), done. Product cards: idle, hover, selected,
owned, unaffordable (the price key says how much more, never hidden).
