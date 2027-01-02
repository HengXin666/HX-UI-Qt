# API parity: HX-UI-Qt vs HX-UI and HX-UI-KT

HX-UI (React, `@hx/ui`) is the source of the component vocabulary. HX-UI-KT generates its enums from HX-UI's
`components.json` (`HxButtonVariant`, `HxButtonSize`), so it always has the same words. HX-UI-Qt follows the same
words by hand; this file is the mapping. A PR that changes a variant, size or tone word updates this file.

Compared against HX-UI `ce935fb` (2.33.0, `src/components/ui/button.tsx`, `badge.tsx`, `alert.tsx`,
`components/ui/timeline.tsx`, `metric-model.ts`, `effects/live-dot.tsx`) and HX-UI-KT `f84c847` (0.7.6,
`hx-ui-kt/src/commonMain/kotlin/com/hengxin/hxui/HxVariants.kt`).

## Deprecation window

The old words still work in 0.31 and print one `console.warn` per instance, naming the new word. They are removed
in 0.32. This is a rename only: an old word resolves to the new one and draws the same pixels, and the gallery
screenshots are identical to main.
The word in effect is readable as `resolvedVariant` (buttons) or `resolvedTone` (Badge, Banner, NoticeCard).

## Button variants

Names only. Each Qt word keeps HX-UI-Qt's own look (as drawn before the rename); no HX-UI styling is adopted.

| HX-UI `variant` | HX-UI-KT `HxButtonVariant` | HX-UI-Qt `Button.variant` | Qt before 0.31 (`kind`) | Look in Qt (unchanged) |
|---|---|---|---|---|
| `default` | `Default` | `default` | `primary` | ink fill, surface text; the one main action |
| `secondary` | `Secondary` | `secondary` (**Qt default**) | `secondary` | quiet neutral fill, no border |
| `outline` | `Outline` | `outline` | `outline` | hairline only |
| `ghost` | `Ghost` | `ghost` | `ghost` | no fill until hover |
| `destructive` | `Destructive` | `destructive` | `destructive` | solid danger; only the confirm of a delete |
| `link` | `Link` | — (not ported) | — | — |
| `shimmer` | `Shimmer` | — (not ported) | — | — |
| — | — | `soft` (Qt only) | `soft` | accent tint |
| — | — | `destructive-secondary` (Qt only) | `danger` | danger text on the secondary fill, danger tint on hover |

HX-UI's default variant is `default`; Qt's stays `secondary`, so `Button {}` with no variant looks as it did.
Qt-only words are named `<intent>-<base variant>`: `destructive-secondary` is a secondary button that says "danger".

## Button sizes

| HX-UI `size` | HX-UI-KT `HxButtonSize` | HX-UI-Qt `Button.size` | Height in Qt (unchanged) |
|---|---|---|---|
| `sm` | `Sm` | `sm` | `Theme.controlHeightSm` |
| `default` | `Default` | `default` (new name; `md` still accepted, no warning) | `Theme.controlHeight` |
| `lg` | `Lg` | `lg` | `Theme.controlHeightLg` |
| `xs`, `icon`, `icon-xs`, `icon-sm`, `icon-lg` | `Xs`, `Icon*` | — (not ported) | — |

`md` is not deprecated: TextField, SegmentedControl, ButtonGroup and LatencyPill still use `sm | md | lg`.
Icon-only buttons stay `IconButton` (or a `Button` with an icon and no text).

## Other button-like components

| Component | New `variant` words | Old `kind` word -> new |
|---|---|---|
| `IconButton` | `ghost` (default) \| `default` \| `destructive-ghost` | `filled` -> `default`, `danger` -> `destructive-ghost` |
| `TitleBarButton` | `ghost` (default) \| `secondary` | `filled` -> `secondary` |
| `HoldButton` | `default` (default) \| `destructive` | `primary` -> `default`, `danger` -> `destructive` |
| `NoticeCard` action `style` | any Button variant | `primary` -> `default`, `danger` -> `destructive-secondary`, `plain` -> `secondary` (kept, no warning: it is notice data) |

`IconButton`'s `destructive-ghost` is a ghost icon that fills with danger on hover (close buttons). HX-UI's
hold-button calls the same choice `tone` (`destructive | brand | primary | success | warning`); Qt keeps `variant`
so every Qt button reads the same. `Card.variant` is a surface choice, not a button variant, and is unchanged.

## Tone vocabulary (Badge, Banner, NoticeCard)

HX-UI's word list for semantic tones, as used by Timeline, Metric, LiveDot and Alert:
`default | muted | brand | info | success | warning | destructive`. Qt uses these words (names only, looks
unchanged); each component takes the subset it draws.

| Component | Tones | Default | Old word -> new | HX-UI counterpart |
|---|---|---|---|---|
| `Badge` | `muted` \| `brand` \| `info` \| `success` \| `warning` \| `destructive` | `muted` | `neutral` -> `muted`, `danger` -> `destructive` | `Badge` `dot` tones (`success \| warning \| destructive \| info \| muted`); `variant` is the fill style |
| `Banner` | `info` \| `success` \| `warning` \| `destructive` | `info` | `error` -> `destructive` | `Alert` `variant` (`default \| info \| success \| warning \| destructive`) |
| `NoticeCard` (+ `NoticeHost.post` `tone`) | `info` \| `success` \| `warning` \| `destructive` | `info` | `danger` -> `destructive` | `Alert` / toast tones |

Notes:

- Qt's Banner is quiet by design (neutral fill, only the icon carries the tone), and its `info` icon is grey,
  where HX-UI's Alert tints the whole box. Same words, different weight.
- HX-UI Badge's `variant` (`default | secondary | destructive | outline | ghost | link`) styles the fill; Qt's
  Badge has `solid` (filled vs tinted) instead. Not mapped yet.
- Not in this change: `ProgressBar`, `StatusLine`, `CheckCard`, `ChainFlow`, `SegmentBar`, `TopologyGraph` and
  `Toaster` still use `neutral` / `danger` / `error`. They move to the same list in a follow-up.

## Migration

```qml
// before                                   // after
Button { kind: "primary" }                  Button { variant: "default" }
Button { kind: "danger" }                   Button { variant: "destructive-secondary" }
Button { size: "md" }                       Button { size: "default" }      // md still works, no warning
IconButton { kind: "filled" }               IconButton { variant: "default" }
IconButton { kind: "danger" }               IconButton { variant: "destructive-ghost" }
TitleBarButton { kind: "filled" }           TitleBarButton { variant: "secondary" }
HoldButton { kind: "danger" }               HoldButton { variant: "destructive" }
Badge { tone: "neutral" }                   Badge { tone: "muted" }         // or leave it out
Badge { tone: "danger" }                    Badge { tone: "destructive" }
Banner { tone: "error" }                    Banner { tone: "destructive" }
NoticeCard { tone: "danger" }               NoticeCard { tone: "destructive" }
```

Every other `kind` word (`secondary`, `ghost`, `outline`, `soft`, `destructive`) keeps its name under `variant`.
