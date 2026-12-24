# Opslance Design System (v2)

The system is CSS-variable **semantic tokens** + a small component kit. It is
dark-first with a full light theme, WCAG-AA checked, and documented live by the
`/design` route inside the app (renders every token and component in both
themes — treat that page as the executable spec).

## 1. Tokens

Defined in `frontend/src/index.css` as RGB channel triplets on
`:root` (dark defaults) and `[data-theme="light"]`; `tailwind.config.js` maps
them to utility names with `<alpha-value>` so opacity modifiers work.

| Token | Purpose |
|---|---|
| `bg` | page background |
| `surface` / `surface-2` | cards / wells, inputs, table header bands |
| `border` | hairlines, card borders |
| `content` / `muted` | primary text / secondary text |
| `primary` | fills with white text: buttons, active states, bars |
| `primary-strong` | brand colour as text; `text-primary` resolves to it, because the fill colour is too dark to read on dark surfaces |
| `accent` (+ `accent-soft`) | highlights, gamification, "earned" states |
| `success` / `warn` / `danger` | pass / caution / fail semantics |

Theme switching flips `data-theme` on `<html>`; an inline pre-paint script in
`index.html` reads `localStorage['ops-theme']` (falling back to
`prefers-color-scheme`) before first paint to avoid flashes. That script is the
only inline script allowed by CSP — its sha256 is pinned in
`frontend/nginx.conf`; if you edit it, recompute the hash
(`python scripts/compute_csp_hash.py`) and update the CSP header.

## 2. Typography

Self-hosted, preloaded WOFF2 (`frontend/public/fonts/`):

- **Space Grotesk** — display face (`font-display`): headings, stat numbers,
  logo. Marketing scale: `text-display-lg` / `text-display-md` (clamp-based).
- **Inter** — UI text (`font-sans`).
- **JetBrains Mono** — terminals, command snippets, tabular numbers
  (`font-mono`; numeric KPIs use `tabular-nums`).

## 3. Component kit (`frontend/src/components/ui`)

Button (6 variants × 3 sizes, loading spinner, focus ring), Card (+ `interactive`
hover lift, `glow` top edge, `CardHeader`), Badge (7 variants, optional status
dot), Tabs (ARIA tablist), Modal (portal, Escape close, focus trap and return,
scroll lock), Toast (context provider + `useToast`), Tooltip, ProgressBar +
ProgressRing (gradient stroke, centered label), Skeleton, EmptyState (icon /
title / description / action), Input, ThemeToggle, Logo.

Conventions baked in: `focus-visible` rings on every interactive element,
`aria-current="page"` navigation, `prefers-reduced-motion` collapses all
animation (including the landing hero's 3D cluster, which renders a single
static frame), labels on all progress indicators, 4.5:1 minimum text contrast
in both themes.

## 4. Motion

Durations: 150ms (hover/focus), 200–300ms (cards, modals), 500–700ms (progress
fills). `framer-motion` powers landing scroll/entrance choreography and is a
separate lazy chunk. Reduced-motion collapses transforms and pulses app-wide.

## 5. Patterns

- **Page frame**: `AppNav` (student) or admin header + `max-w-7xl` container,
  `space-y-8` sections, skip-to-content link (`#main`).
- **KPI stat cards**: `Card p-6` + uppercase muted label + `font-display text-3xl`
  value + muted sub-line. Used on dashboard, progress, achievements, analytics.
- **Data tables**: full-width, `divide-y divide-border`, uppercase muted header
  band on `bg-surface-2/50`, right-aligned numerics with `tabular-nums`.
- **Charts**: dependency-free inline SVG using token colors
  (`fill-primary`, `stroke-border`, …) — see `AdminAnalytics` `DailyChart` and
  the dashboard `Heatmap`; every `<svg role="img">` carries an `aria-label`.
- **Loading / empty / error**: every page ships Skeleton grids for first paint,
  `EmptyState` for no-data (with a primary action) and for retryable failures.
- **Grading feedback**: success/danger badges with dots, `+N XP` accent badges.

## 6. Lab workspace (`frontend/src/components/runner`)

The workspace is a tool people look at for two hours: calm, dense, no glow,
gradient, confetti or emoji. Text is at least 14 px. Icons come from `lucide-react`.

- **Layout**: one header row, question panel left, terminal right. `SplitPane`
  divides them by mouse, touch or keyboard (arrows, Home, End) between 28 and
  65 percent and stores the size. It is built for 1024 px and up; below that the
  panes stack. Results, mistakes and progress work from 360 px.
- **Status**: `StatusLabel` always pairs an icon with a word (Passed, Not passed,
  Submitted, Not checked). Never show status by colour alone.
- **Check feedback**: `CheckResults`, one row per sub-check: icon, name,
  `expected` and `actual` in mono, then the message when it failed. It sits in a
  live region and scrolls into view after a check.
- **Exam mode**: `toAttempt` in `model.ts` drops results, hints and score while an
  exam runs. Hide things there, not in components.
- **Time**: `Countdown` ticks on its own, announces 15, 5 and 1 minute, and turns
  to `danger` with a warning icon for the last five. Nothing pulses.
- **Markdown**: only through `components/Markdown`, which sanitises and adds copy
  buttons. Never pass `marked` output to `dangerouslySetInnerHTML` yourself.
- **Terminal**: colours come from the tokens and follow the theme. Connection
  state is shown in the tab bar and never written into the terminal. F6 moves
  between the terminal and the question panel, since the shell keeps Tab.
- **Destructive steps** (reset, end lab, finish) go through `ConfirmModal`. The
  text says exactly what is lost and what is kept.

`npx playwright test workspace` runs the workspace against a mocked API;
`SHOTS=<dir>` also saves screenshots, `PW_CHANNEL=chrome` uses installed Chrome.

## 7. Adding a component

1. Build it on tokens only — no raw hex values, no `text-gray-*`.
2. Wire keyboard + ARIA + focus ring + reduced-motion before merging.
3. Add it to `ui/index.ts` exports and to the `/design` showcase page
   (`frontend/src/pages/DesignSystem.tsx`).
4. Add/extend a unit test in `frontend/tests/unit/`.
