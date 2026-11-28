---
name: AID Play
colors:
  surface: '#111318'
  surface-dim: '#111318'
  surface-bright: '#37393f'
  surface-container-lowest: '#0c0e13'
  surface-container-low: '#1a1b21'
  surface-container: '#1e1f25'
  surface-container-high: '#282a2f'
  surface-container-highest: '#33353a'
  on-surface: '#e2e2e9'
  on-surface-variant: '#c9c4d8'
  inverse-surface: '#e2e2e9'
  inverse-on-surface: '#2e3036'
  outline: '#938ea1'
  outline-variant: '#484555'
  surface-tint: '#cabeff'
  primary: '#cabeff'
  on-primary: '#31009a'
  primary-container: '#7657f6'
  on-primary-container: '#fffaff'
  inverse-primary: '#603edf'
  secondary: '#44ddbc'
  on-secondary: '#00382d'
  secondary-container: '#00be9f'
  on-secondary-container: '#004639'
  tertiary: '#ffb781'
  on-tertiary: '#4e2600'
  tertiary-container: '#b25d00'
  on-tertiary-container: '#fffaf8'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#e6deff'
  primary-fixed-dim: '#cabeff'
  on-primary-fixed: '#1c0062'
  on-primary-fixed-variant: '#481ac7'
  secondary-fixed: '#68fad8'
  secondary-fixed-dim: '#44ddbc'
  on-secondary-fixed: '#002019'
  on-secondary-fixed-variant: '#005142'
  tertiary-fixed: '#ffdcc4'
  tertiary-fixed-dim: '#ffb781'
  on-tertiary-fixed: '#2f1400'
  on-tertiary-fixed-variant: '#6f3800'
  background: '#111318'
  on-background: '#e2e2e9'
  surface-variant: '#33353a'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 36px
    fontWeight: '700'
    lineHeight: 44px
    letterSpacing: -0.02em
  display-lg-mobile:
    fontFamily: Inter
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 34px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 32px
    letterSpacing: -0.015em
  headline-md:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 28px
    letterSpacing: -0.01em
  title-lg:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '600'
    lineHeight: 24px
    letterSpacing: -0.005em
  title-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '600'
    lineHeight: 22px
    letterSpacing: 0em
  body-lg:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
    letterSpacing: 0em
  body-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: 20px
    letterSpacing: 0em
  label-lg:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.01em
  caption:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
    letterSpacing: 0.01em
  metadata:
    fontFamily: Inter
    fontSize: 11px
    fontWeight: '500'
    lineHeight: 14px
    letterSpacing: 0.02em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  gutter: 1rem
  margin: 1rem
  space-xs: 0.25rem
  space-sm: 0.5rem
  space-md: 1rem
  space-lg: 1.5rem
  space-xl: 2rem
---

## Brand & Style

**AID Play** by AID Tecnologia is a modern, premium live television streaming and IPTV mobile application built for Flutter. The brand personality is **confident, cinematic, and effortless**—stripping away the cluttered, dated interfaces common in traditional IPTV players in favor of a sleek, content-first experience.

The target audience consists of mobile-first viewers who expect the polish of top-tier streaming platforms when watching live sports, news, and entertainment on the go. The UI evokes **calm immersion and immediate clarity**: dark, cinema-grade surfaces recede into the background so high-resolution channel artwork and live video streams take center stage.

This design system blends **Dark-Mode Minimalism** with **Tonal Layering** and restrained **Glassmorphism**:
- **Dark-Mode Minimalism:** Generous breathing room, crisp `Inter` typography, and zero unnecessary chrome.
- **Tonal Layering:** Subtle shifts in charcoal and slate-navy surfaces establish hierarchy without heavy drop shadows.
- **Restrained Glassmorphism:** Translucent, blurred overlays are reserved exclusively for floating video player controls, live status pills, and modal backdrops over active video.

## Colors

The palette is engineered for low-light viewing comfort and high legibility on OLED mobile screens, anchoring the interface in deep charcoal neutrals with vibrant, purposeful accents.

### Surface & Neutral Hierarchy
- **Surface / Background (`#111318`):** Deep charcoal canvas used for the main app scaffold, cards, list rows, and bottom navigation bar.
- **Lowest (`#0c0e13`):** Deepest layer, used behind full-bleed carousels and gradient scrims.
- **Elevated Surface (`#1e1f25` / `#282a2f`):** Modals, bottom sheets, active dropdowns, and focused/pressed card states.
- **Dividers (`#484555`):** Hairline 1px borders and structural separators between EPG rows or settings items.

### Text Hierarchy
- **Main Text (`#e2e2e9`):** Crisp off-white for screen titles, channel names, and primary body copy.
- **Secondary Text (`#c9c4d8`):** Muted cool gray for metadata, timestamps, program descriptions, and inactive navigation labels.

### Accents & Semantics
- **Primary (`#cabeff`) / Primary Container (`#7657f6`):** The indigo-violet tonal pair. Primary Container is used for primary CTAs, active navigation indicators, focused input rings, and selected category chips; Primary is the lighter tint for containers and text-on-container.
- **Secondary (`#44ddbc`):** Teal-mint used sparingly for live stream indicators, "Now Playing" badges, and secondary confirmation states.
- **Tertiary (`#ffb781`):** Warm peach for ratings, highlights, and supportive emphasis.
- **Error (`#ffb4ab`):** Soft coral for stream connection failures, form validation errors, and destructive actions.

> These values match the frontmatter tokens and the 18 `code.html` prototypes. The earlier narrative palette (violet as primary, near-black canvas, cool-white text, coral error) is deprecated — see ADR-009. Always use tokens, never isolated hex values.

## Typography

**Inter** is used across all typographic roles for its exceptional legibility at small sizes, clean geometric proportions, and tabular-numeral support—ideal for live timestamps and channel numbers.

- **Display & Screen Titles (`display-lg-mobile`, `headline-lg`):** Tight letter-spacing (`-0.015em` to `-0.02em`) and bold weights anchor hero banners and top-level screen headers.
- **Section & Channel Titles (`headline-md`, `title-lg`, `title-md`):** Semi-bold (`600`) weights clearly separate category headers and channel names from program descriptions.
- **Body Copy (`body-lg`, `body-md`):** Regular (`400`) weight with generous line-height (`1.4x–1.5x`) ensures comfortable reading for EPG synopses and settings.
- **Captions & Metadata (`label-lg`, `caption`, `metadata`):** Medium to semi-bold weights with slightly positive tracking (`+0.01em` to `+0.02em`) keep live badges, resolution tags (`4K`, `HD`), and broadcast times crisp even at `11px–12px`.

## Layout & Spacing

The layout uses a **4-column fluid grid** on mobile viewports, scaling to **8 columns** on tablets and **12 columns** on landscape/desktop views.

### Breakpoints & Adaptation
- **Mobile (`< 600px`):** 4-column fluid grid with `16px` (`1rem`) outer margins and `16px` gutters. Channel grids display 2 columns; horizontal carousels bleed edge-to-edge with `16px` leading padding.
- **Tablet (`600px – 1024px`):** 8-column fluid grid with `24px` (`1.5rem`) outer margins. Channel grids expand to 3–4 columns, and the EPG guide splits into a master-detail view.
- **Desktop / Landscape (`> 1024px`):** 12-column fluid grid with `32px` (`2rem`) outer margins, supporting multi-column channel browsing and side-by-side player/guide layouts.

### Spacing Rhythm
All component padding and element gaps strictly follow a 4px base unit (`space-xs` = `4px`, `space-sm` = `8px`, `space-md` = `16px`, `space-lg` = `24px`, `space-xl` = `32px`), ensuring predictable vertical rhythm between section headers, carousels, and list items.

## Elevation & Depth

Because the interface operates in a dark-mode-first environment, depth is communicated primarily through **tonal surface layering** rather than heavy drop shadows:

- **Base Layer (`#111318`):** The deepest canvas, reserved for the app background.
- **Surface Layer (`#1e1f25`):** Cards, EPG rows, and bottom navigation sit one step above the canvas, creating clean separation without visual noise.
- **Elevated Layer (`#282a2f`):** Bottom sheets, dialogs, and active/focused states rise another step, subtly illuminated by their lighter slate-navy tone.
- **Low-Contrast Outlines (`#484555`):** Hairline `1px` dividers reinforce structure inside dense lists and EPG timelines.
- **Glassmorphic Overlays:** Floating video player controls, live status pills, and mini-player bars use semi-transparent `#0c0e13` (at 70%–80% opacity) paired with a `12px–16px` backdrop blur so underlying video remains subtly visible.

## Shapes

The shape language is **restrained and modern** (`roundedness: 2`), balancing soft, approachable corners with the precision of a media-first application:

- **Channel & Content Cards:** `12px` to `16px` (`rounded-lg`) corner radii frame channel artwork cleanly without clipping logos or thumbnails.
- **Buttons & Input Fields:** `12px` corner radii for primary/secondary buttons and search bars; `9999px` (pill) is reserved strictly for compact filter chips and `LIVE` status badges.
- **Bottom Sheets & Modals:** `20px–24px` (`rounded-xl`) top corners soften full-width overlays on mobile screens.

## Components

### Buttons
- **Primary Button:** Solid `#7657f6` fill, `#e2e2e9` `label-lg` text, `12px` corner radius, `48px` minimum height for comfortable mobile touch targets.
- **Secondary / Ghost Button:** `#282a2f` fill or transparent with a `1px` `#484555` border and `#e2e2e9` text.
- **Icon Buttons:** `40px × 40px` touch target, `#e2e2e9` icon, subtle `#282a2f` circular or `12px` rounded backdrop on press.

### Chips & Badges
- **Category Filter Chips:** Pill-shaped (`9999px`), `32px` height. Inactive state uses `#1e1f25` with `#c9c4d8` text; active state uses `#7657f6` fill with `#e2e2e9` text.
- **Live & Quality Badges:** Compact pills (`4px` vertical, `8px` horizontal padding) using `#44ddbc` (teal-mint) for `LIVE` indicators and `#282a2f` with `#c9c4d8` text for `4K`/`HD` tags.

### Cards
- **Live Channel Card:** `#1e1f25` surface, `12px–16px` corner radius, `16:9` or `1:1` high-resolution channel artwork at the top, followed by `12px` padding, `title-md` channel name, and `caption` current program title.
- **Hero Featured Card:** Full-width or `85%` viewport width in horizontal carousels, `16px` radius, bottom-aligned linear gradient scrim (`#0c0e13` at 90% opacity) to guarantee text legibility over artwork.

### Lists & EPG Rows
- **Channel / Program Row:** `#1e1f25` background with `1px` `#484555` bottom divider, `16px` horizontal padding, leading channel logo (`48px × 48px` in a `12px` rounded container), `title-md` title, `metadata` broadcast time, and a subtle `#7657f6` progress bar for currently airing programs.

### Input Fields
- **Search & Login Inputs:** `#1e1f25` fill, `1px` `#484555` border, `12px` radius, `48px` height. Focus state transitions the border to `#7657f6`; error state transitions to `#ffb4ab` with a `caption` helper message below.

### Checkboxes & Radio Buttons
- **Selection Controls:** `20px × 20px` hit-visuals with `44px` touch targets. Unchecked state uses a `1.5px` `#c9c4d8` border; checked state fills with `#7657f6` and a `#e2e2e9` checkmark/dot.

### Product-Specific Components
- **Video Player Overlay:** Glassmorphic `#0c0e13` (75% opacity, `16px` blur) top and bottom bars housing back navigation, channel title, quality selector, and `#7657f6` scrub/live-edge indicator.
- **Persistent Mini-Player:** Docked above the bottom navigation bar on `#282a2f` surface with `12px` radius, showing a compact `16:9` live thumbnail, channel name, and play/pause/close controls.