---
name: "Markwise"
description: "A calm, minimalist, Apple-native Markdown writing studio built around a single continuous WYSIWYG Live Preview canvas and high-readability editorial typography."
---

## Overview

Markwise is a pure, ultra-minimalist monochrome Markdown writing and editing studio designed for macOS, iPadOS, and iOS. Its personality is **starkly clean, quiet, disciplined, and editorial**—establishing hierarchy exclusively through surface value, typography, generous whitespace, and hairline dividers without colored accents, warm/brown/yellow tints, heavy drop shadows, or decorative chrome.

**Design Style:** Pure Monochrome Minimalism with tonal grayscale surface layering, ultra-fine 0.5pt–1px hairline dividers, and crisp 1.5px linear iconography.

**Core Product Constraints (Do's and Don'ts):**
- **Single Continuous WYSIWYG Canvas Only:** Users edit directly inside the rendered document. Never create split-pane source + preview views, source/preview tabs, or a source-mode toggle.
- **Inline Focused Syntax Reveal:** Non-focused blocks render formatted Markdown with syntax markers hidden (preserving width without horizontal shift). Focused lines subtly reveal muted monospace syntax markers (`#`, `**`, `` ` ``, `- [ ]`) in place.
- **Pure Monochrome Discipline:** Use only black, white, and neutral grays (`#111111` to `#FFFFFF`). Avoid colored accents, warm/brown/yellow tints, or heavy solid fills.

## Colors

The palette is strictly monochrome across both modes:
- **Light Mode (Pure Paper & Monochrome Gray):** `#F7F7F7` app backdrop, `#EFEFEF` library rail, `#F3F3F3` file tree, `#FFFFFF` document canvas, `#111111` primary ink, `#555555` secondary ink, `#8E8E93` muted ink, `#E6E6E6` active selection fill, `#E2E2E2` hairline dividers, and `#F4F4F4` code block surface.
- **Dark Mode (True Monochrome Charcoal & White Ink):** `#111111` app backdrop, `#0D0D0E` library rail, `#151515` file tree, `#171717` document canvas, `#F5F5F5` primary ink, `#A3A3A3` secondary ink, `#6E6E6E` muted ink, `#2A2A2A` active selection fill, `#262626` hairline dividers, and `#121212` code block surface.

```yaml
colors:
  light:
    primary: "#111111"
    on-primary: "#FFFFFF"
    primary-container: "#E6E6E6"
    on-primary-container: "#111111"
    secondary: "#555555"
    on-secondary: "#FFFFFF"
    secondary-container: "#E2E2E2"
    on-secondary-container: "#111111"
    tertiary: "#333333"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#EBEBEB"
    on-tertiary-container: "#111111"
    error: "#DC2626"
    on-error: "#FFFFFF"
    error-container: "#F4F4F4"
    on-error-container: "#991B1B"
    background: "#F7F7F7"
    on-background: "#111111"
    surface: "#FFFFFF"
    surface-dim: "#E2E2E2"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F4F4F4"
    surface-container: "#F3F3F3"
    surface-container-high: "#EFEFEF"
    surface-container-highest: "#E6E6E6"
    on-surface: "#111111"
    surface-variant: "#F3F3F3"
    on-surface-variant: "#555555"
    outline: "#8E8E93"
    outline-variant: "#E2E2E2"
    inverse-surface: "#111111"
    inverse-on-surface: "#F5F5F5"
    inverse-primary: "#F5F5F5"
  dark:
    primary: "#F5F5F5"
    on-primary: "#111111"
    primary-container: "#2A2A2A"
    on-primary-container: "#F5F5F5"
    secondary: "#A3A3A3"
    on-secondary: "#111111"
    secondary-container: "#262626"
    on-secondary-container: "#F5F5F5"
    tertiary: "#D4D4D4"
    on-tertiary: "#111111"
    tertiary-container: "#262626"
    on-tertiary-container: "#F5F5F5"
    error: "#F87171"
    on-error: "#111111"
    error-container: "#262626"
    on-error-container: "#F87171"
    background: "#111111"
    on-background: "#F5F5F5"
    surface: "#171717"
    surface-dim: "#0D0D0E"
    surface-bright: "#262626"
    surface-container-lowest: "#171717"
    surface-container-low: "#121212"
    surface-container: "#151515"
    surface-container-high: "#0D0D0E"
    surface-container-highest: "#2A2A2A"
    on-surface: "#F5F5F5"
    surface-variant: "#151515"
    on-surface-variant: "#A3A3A3"
    outline: "#6E6E6E"
    outline-variant: "#262626"
    inverse-surface: "#F5F5F5"
    inverse-on-surface: "#171717"
    inverse-primary: "#111111"
```

## Typography

**Epilogue** brings crisp geometric structure to document titles and H1/H2 headings, while **Geist** handles UI chrome, sidebar trees, and long-form body prose with generous x-height and open counters. **Geist Mono** renders fenced code blocks, inline code, gutter heading badges (`H1`–`H6`), and muted Markdown syntax markers.

```yaml
typography:
  display-lg:
    fontFamily: "Epilogue"
    fontSize: 36px
    fontWeight: 600
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Epilogue"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 36px
    letterSpacing: -0.3px
  headline-lg:
    fontFamily: "Epilogue"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 32px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Epilogue"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.15px
  title-md:
    fontFamily: "Geist"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Geist"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 28px
    letterSpacing: 0px
  body-md:
    fontFamily: "Geist"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Geist"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Geist"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.1px
  mono-md:
    fontFamily: "Geist Mono"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Geist Mono"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
```

## Layout & Spacing

Markwise uses a **Three-Column Desktop App Shell** on macOS (`1280px+`):
1. **Left Library Rail (`184px`):** Cleanly expanded icon + label rows for libraries (`个人笔记`, `工作库`, `阅读库`), right-aligned `...` trigger, and `+ 新建库` pinned at the bottom.
2. **Adjacent File-Tree Column (`248px`):** Active library header, `目录与简介` quick link, `新建文稿` and `新建文件夹` actions, collapsible folder/document tree, and `最近删除` pinned at the bottom.
3. **Main WYSIWYG Canvas (`flex-1`):** Centered editorial measure (`max-w-prose` ~`68ch`) flanked by a unified `56px` left gutter on wide/desktop (`44px` on compact/mobile) where `H1`/`H2`/`H3` badges + fold chevrons and table action icons align on a single vertical axis.

A strict `4px` / `8px` spacing scale governs all internal padding and vertical rhythm.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 48px
```

## Elevation & Depth

Hierarchy relies on **tonal surface shifts** and **0.5pt–1px hairline dividers** (`outline-variant` at low opacity) rather than drop shadows.
- **Resting workspace panes:** Flat tonal separation (`surface-container-low` -> `surface-container` -> `surface-container-lowest`) with 1px `outline-variant` hairlines.
- **Floating popovers & modal dialogs:** Apple-native translucent frosted surface (`bg-light-surface-container-lowest/90 backdrop-blur-md`), 1px `outline-variant` hairline border, and a soft ambient shadow (`0 12px 32px -8px rgba(26, 27, 31, 0.12)`).

## Shapes

Corner radii follow macOS native proportions: compact `4px`–`6px` for sidebar rows and gutter badges, `8px` for code blocks and tables, and `12px` for floating popovers and modal sheets.

```yaml
rounded:
  sm: 4px
  DEFAULT: 6px
  md: 8px
  lg: 12px
  xl: 16px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp, quiet, and immediate. Hover highlights and disclosure chevrons respond in `120ms`; floating popovers enter with a subtle `180ms` deceleration curve. Nothing loops or bounces.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 180ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 120ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Calm, concise, and native to Chinese/bilingual macOS productivity software.
- **Terminology:** Consistently use `库` (Library), `文件夹` (Folder), `文稿` (Document), `目录与简介` (Outline & Intro), and `最近删除` (Recently Deleted).
- **Metadata & Numbers:** Word counts and timestamps use `tabular-nums` in quiet `label-sm` `outline` text (e.g., `1,284 字 · 更新于 今天 09:42`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Dropdown Menu** → `@components/dropdown-menu.html` — `dropdown-menu-standard`, `dropdown-menu-with-icon`, `dropdown-menu-with-submenu`
- **List** → `@components/list.html` — `list-single`, `list-two-line`, `list-leading-icon`, `list-trailing-action`, `list-interactive`, `list-interactive-2`
- **Table** → `@components/table.html` — `table-standard`, `table-interactive`, `table-selectable`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
