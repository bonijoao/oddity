---
name: oddity
description: Parameter-free outlier detection for R, set as a Swiss scientific poster.
colors:
  paper: "#f3f3ef"
  paper-2: "#e8e8e1"
  ink: "#141413"
  ink-2: "#45453f"
  ink-3: "#66665f"
  hair: "#c9c9c0"
  spot: "#e8451e"
  spot-ink: "#a3300d"
  paper-dark: "#121211"
  paper-2-dark: "#1d1d1b"
  ink-dark: "#ecece6"
  ink-2-dark: "#bdbdb5"
  ink-3-dark: "#9a9a92"
  hair-dark: "#3a3a35"
  spot-ink-dark: "#ff8f6b"
typography:
  wordmark:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(4rem, 8.4vw, 6rem)"
    fontWeight: 870
    lineHeight: 0.86
    letterSpacing: "-0.045em"
    fontVariation: "'wdth' 125"
  display:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(2.1rem, 4.2vw, 3.6rem)"
    fontWeight: 830
    lineHeight: 1
    letterSpacing: "-0.035em"
    fontVariation: "'wdth' 118"
  headline:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "clamp(1.45rem, 2.2vw, 1.85rem)"
    fontWeight: 780
    lineHeight: 1.12
    letterSpacing: "-0.02em"
    fontVariation: "'wdth' 112"
  title:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.2rem"
    fontWeight: 750
    lineHeight: 1.2
    fontVariation: "'wdth' 106"
  body:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "1.0625rem"
    fontWeight: 400
    lineHeight: 1.6
  label:
    fontFamily: "Archivo, ui-sans-serif, system-ui, sans-serif"
    fontSize: "0.85rem"
    fontWeight: 700
    lineHeight: 1
    letterSpacing: "0.01em"
  code:
    fontFamily: "JetBrains Mono, ui-monospace, Consolas, monospace"
    fontSize: "0.84rem"
    fontWeight: 400
    lineHeight: 1.62
    fontFeature: "'tnum' 1, 'liga' 0"
rounded:
  none: "0px"
  code: "2px"
spacing:
  gut: "clamp(1.25rem, 3.2vw, 3rem)"
  mast: "3.75rem"
  col-gap: "1.5rem"
  band-y: "clamp(3.5rem, 8vw, 6rem)"
components:
  button-primary:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
    rounded: "{rounded.none}"
    padding: "0 1.25rem"
    height: "3rem"
  button-primary-hover:
    backgroundColor: "{colors.spot}"
    textColor: "{colors.ink}"
  button-quiet:
    backgroundColor: "transparent"
    textColor: "{colors.ink}"
    rounded: "{rounded.none}"
    padding: "0 1.25rem"
    height: "3rem"
  button-quiet-hover:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
  code-block:
    backgroundColor: "{colors.paper-2}"
    textColor: "{colors.ink}"
    typography: "{typography.code}"
    rounded: "{rounded.none}"
    padding: "1rem 4.5rem 1rem 1.15rem"
  copy-button:
    backgroundColor: "{colors.paper-2}"
    textColor: "{colors.ink-2}"
    rounded: "{rounded.none}"
    padding: "0.45rem 0.55rem"
    height: "2rem"
  copy-button-done:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
  opener:
    backgroundColor: "{colors.spot}"
    textColor: "{colors.ink}"
    typography: "{typography.display}"
    padding: "clamp(2rem, 4vw, 3.25rem) clamp(1.25rem, 3vw, 3rem) 1.5rem"
  masthead:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    height: "{spacing.mast}"
  row-link-hover:
    backgroundColor: "{colors.spot}"
    textColor: "{colors.ink}"
  search-dialog:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    rounded: "{rounded.none}"
    width: "min(42rem, calc(100vw - 1.5rem))"
---

# Design System: oddity

## Overview

**Creative North Star: "The Two-Ink Poster"**

The site is a Swiss scientific poster for one statistical mechanism, tail probabilities. Neutral paper, ink black, and one vermilion spot ink that never decorates: it either owns a whole field (the hero explorer, the docs opener, a hovered row) or marks a single state (the current nav item, a link underline, a focus ring). Structure is drawn with heavy black rules rather than boxes, cards, or shadows.

Type is one grotesk across its width axis. Archivo runs expanded and very heavy for the wordmark and headings, normal width for reading. JetBrains Mono appears only where the content is code or a number that came out of code. Every quantity is set in tabular figures. Layout is a strict 12-column grid, flush-left and ragged-right, with headings in the first four columns and content in the remaining eight.

The world refuses the category default for package sites (dark gradient hero over a row of feature cards) and its academic opposite (cream paper with a serif). The built hero splits 4/8 columns, not the 5/7 the direction named; the build is the record.

**Key Characteristics:**
- Two inks plus paper; vermilion fills fields, never tints them.
- Square corners everywhere; 2px is the only radius, on inline code.
- Rules (3px, 2px, 1.5px, 1px) are the structure; no shadows, no cards.
- One family on a width axis (62% to 125%), mono only for code and numbers.
- Tabular figures for every quantity.

## Colors

Paper and ink in a near-neutral olive-grey cast, with one hot vermilion that behaves like a second printing plate.

### Primary
- **Vermilion Spot** (#e8451e): the second ink. Fills the hero explorer field, the docs opener band, hovered list rows, the current sidebar item, the selected search result, text selection. Also the link underline, the active-tab and current-nav bar, the method rule, and the focus outline. Identical in light and dark themes.
- **Burnt Spot Ink** (#a3300d light, #ff8f6b dark): vermilion darkened (or lightened in dark mode) to text contrast; used only for syntax keywords and literals, and list markers in prose.

### Neutral
- **Poster Paper** (#f3f3ef; dark #121211): page ground, masthead, dialog.
- **Paper 2** (#e8e8e1; dark #1d1d1b): code blocks, inline code, hover wash on tools, sidebar links, pager.
- **Ink** (#141413; dark #ecece6): text and every structural rule.
- **Ink 2** (#45453f; dark #bdbdb5): secondary prose, descriptions, pitch.
- **Ink 3** (#66665f; dark #9a9a92): meta text, hints, comments in code, inactive tabs.
- **Hairline** (#c9c9c0; dark #3a3a35): thin dividers inside lists, tables, and the sidebar edge.

### Named Rules
**The Field Rule.** Vermilion appears either as a whole filled field or as a single state mark. Never as a tint, gradient, badge background, or decorative accent.

**The Fixed-Ink Rule.** Anything set on vermilion uses ink #141413 in both themes (the `--field-ink` token), because the spot does not change in dark mode.

**The Two-Inks-in-the-Figure Rule.** The hero plot draws only in field ink on vermilion, with field paper (#f3f3ef) for selected markers. No greys, no third hue; de-emphasis is opacity (0.3), not color.

## Typography

**Display Font:** Archivo variable (weight 100-900, width 62%-125%), with ui-sans-serif and system-ui fallbacks. Expanded and near-black weight it reads as a poster; at normal width it is a plain reading grotesk.
**Mono Font:** JetBrains Mono (400-700), ligatures off, for code, version tags, axis ticks, readout values, ORCID IDs, and keyboard hints.

### Hierarchy
- **Wordmark** (870, width 125%, clamp(4rem, 8.4vw, 6rem), line-height 0.86, -0.045em): lowercase "oddity" on the home hero only.
- **Display** (830, width 118%, clamp(2.1rem, 4.2vw, 3.6rem), line-height 1, -0.035em): docs page H1 inside the opener. Band H2s on home sit close (820, width 118%, up to 3rem).
- **Claim** (720, width 108%, clamp(1.45rem, 2.2vw, 1.95rem), line-height 1.12): the one-line home claim.
- **Headline** (780, width 112%, clamp(1.45rem, 2.2vw, 1.85rem), line-height 1.12): prose H2, always under a 3px ink rule. Home "why" H3s and next-list titles use the same 780/112% voice.
- **Title** (750, width 106%, 1.2rem): prose H3.
- **Body** (400, 1.0625rem, line-height 1.6, 70ch measure in prose; 1rem under 720px).
- **Label** (600-800, 0.8-0.95rem, width up to 112%): tabs, nav, sidebar heads, TOC head, dial labels.
- **Code** (JetBrains Mono, 0.84rem, line-height 1.62; inline at 0.86em).

### Named Rules
**The Width-Axis Rule.** Hierarchy is weight plus width, not a second family: the higher the rank, the heavier and wider (106% to 125%). Reading text stays at normal width.

**The Tabular Rule.** Every quantity (scores, ranks, versions, table cells, readouts) uses `font-variant-numeric: tabular-nums`.

## Layout

A 12-column grid with 1.5rem column gaps, max width 1600px, side gutter `clamp(1.25rem, 3.2vw, 3rem)`. On home, heads take columns 1-4 and bodies columns 5-12 (hero copy 1-4, vermilion field 5-12 bleeding to the viewport edge). Home bands are separated by a 3px ink top rule with vertical padding `clamp(3.5rem, 8vw, 6rem)` top. Docs use a 16.5rem sticky sidebar plus a body of a 46rem prose column and a 13rem sticky TOC.

Breakpoints: 1240px (TOC hides; explorer readout stacks under the plot), 1000px (grid collapses to one column; sidebar becomes a toggle), 720px (masthead 3.25rem; primary nav moves to a fixed bottom bar; body 1rem).

## Elevation & Depth

Flat. No shadows anywhere; depth is never implied. Layering is done by fills (paper, paper-2, vermilion) and rules. The only `box-shadow` is a zero-offset spread on a targeted argument row (`0 0 0 0.5rem var(--paper-2)`), which extends the paper-2 wash rather than lifting it. The search dialog sits on a 55% ink backdrop with a 3px ink border, no shadow.

**The Rule-Not-Shadow Rule.** Separation is a rule: 3px ink for major sections (masthead, bands, prose H2, pager, dialog), 2px ink for sub-heads and first list rows, 1.5px ink for rows on home, 1px hairline for rows inside docs lists and tables.

## Shapes

Square. Every button, field, dialog, slider thumb, and tag has 0 radius; inline code alone carries 2px. Bordered tags (version, kbd, aliases, search kind) use 1-1.5px outlines. Arrows are inline SVG icons (`.i`, 1.1em) and shift 3px right on hover. Motion uses one curve, `cubic-bezier(0.16, 1, 0.3, 1)`, for 0.2-0.9s, and turns off under reduced motion.

## Components

### Buttons
Blunt and heavy. Ink fill, paper text, 700 weight at width 110%, 3rem tall, 0 1.25rem padding, 2px ink border. Hover floods to vermilion with ink text. The quiet variant is transparent with ink text and fills to ink on hover.

### Masthead
Sticky paper bar 3.75rem tall closed by a 3px ink rule. Logo (ring plus vermilion dot) with an expanded 850-weight wordmark, a mono version tag in a 1.5px box, primary nav with a 3px underline (ink on hover, vermilion when current), and a bordered search trigger with a kbd hint. Under 720px the nav becomes a fixed bottom bar with the current item marked by a vermilion top bar.

### Opener band
Full-width vermilion field heading every docs page: display H1, 1.12rem lede, outlined alias tags, a source line under a 1.5px ink rule. All text fixed ink #141413.

### Code block and copy
Paper-2 slab under a 2px ink top rule, mono 0.84rem, horizontal scroll, right padding reserved for the copy button. Copy sits top-right: 0.72rem 600 label, 1.5px hairline border; hover sharpens to ink; done state inverts to ink fill. Syntax: functions bold, keywords and literals in burnt spot ink, comments ink-3 italic, output ink-2 upright.

### Install tabs
Text tabs, 700 at 0.85rem, with a 3px bottom bar: transparent, then vermilion when selected; inactive tabs ink-3.

### Arguments list and reference list
Ruled rows, never cards. Arguments: 10.5rem name column (mono 700) plus description; first row under a 2px ink rule, others 1px hairline; a targeted row washes paper-2. Reference list: 15rem name column plus summary; whole row floods vermilion on hover. Home next-list rows do the same with 1.5px ink rules and slide 0.5rem right.

### Hero explorer (signature)
The vermilion field holding the ECOD scatter of real points with marginal tail-probability curves, all drawn in field ink. Selecting a point dims the rest to 0.3 opacity, draws dashed crosshairs, and reports rank and per-column score terms in a ruled readout (mono values, tabular). Outliers are ringed in field paper. A square-thumbed range slider (3px ink track, paper thumb with 2.5px ink border) moves only the threshold.

### Search dialog
Paper panel, 3px ink border, square, enters with a 8px drop and fade. Input at 1.15rem 500; results are ruled rows with a mono kind tag; the selected result floods vermilion; matches are underlined in vermilion, not highlighted.

### Pager
Two cells under 3px ink rules: small ink-3 direction line with arrow, then a 750-weight title. Hover washes paper-2.

### Footer
Solid ink block (#141413 in both themes) with paper text (#ecece6), on the 12-column grid: mark in 1-4, text in 5-9, links in 10-12.

## Do's and Don'ts

### Do:
- **Do** fill whole regions with vermilion (#e8451e) and set ink #141413 on it in both themes.
- **Do** separate sections with ink rules: 3px for major breaks, 2px for heads, 1.5px or 1px for rows.
- **Do** build hierarchy with Archivo weight and width (106% to 125%), keeping reading text at normal width.
- **Do** use JetBrains Mono only for code, versions, and numbers from code, with tabular figures.
- **Do** keep every corner square; inline code is the only 2px radius.
- **Do** place heads in columns 1-4 and content in 5-12 on the 12-column grid.

### Don't:
- **Don't** add shadows, cards, or rounded panels; a rule or a fill does the job.
- **Don't** introduce a second hue, a gradient, or a vermilion tint; the figure uses two inks only.
- **Don't** add a second sans or a serif; Archivo's width axis covers display and text.
- **Don't** use a dark gradient hero over a row of feature cards, or a cream-and-serif academic page.
- **Don't** put greys inside the hero figure; de-emphasize with opacity.
