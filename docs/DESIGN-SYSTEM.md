# Design System

## Source and evidence
The supplied showcase video is treated as the existing visual reference. Visible traits include a blue-to-sky gradient hero, white rounded navigation, dark high-contrast CTA, bold clean sans-serif headline, pale cool-gray workspace, blue active navigation and white cards. Exact source tokens and original fonts were not supplied; values must be centralized and treated as inferred until recovered.

## Design principles
- Clear, trustworthy, modern and approachable; sponsorship work should feel organized, not like a generic admin template.
- Landing, authentication, onboarding, workspace, public media kit and Admin Console share one semantic token system.
- Use compact, information-dense workspace layouts while preserving readable whitespace.
- Prioritize clear hierarchy, predictable navigation, legible tables and visible workflow status.
- Avoid decorative type for functional content; use motion sparingly and honor reduced-motion preferences.

## Typography
Fallback stack pending source recovery:
- Headings: Plus Jakarta Sans
- Body/UI: Inter
- Numeric/code: JetBrains Mono

Scale: display 56/64, h1 40/48, h2 32/40, h3 24/32, h4 20/28, body-lg 18/28, body 16/24, small 14/20, caption 12/16. Mobile display 36/44, h1 32/40, h2 26/34. Weights 400/500/600/700. Use tabular numerals for money and metrics.

## Color direction
Use semantic tokens rather than raw color literals: background, surface, surface-muted, border, text, text-muted, primary, primary-foreground, accent, success, warning, danger and info. Primary is blue-led to match the supplied showcase. The exact blue ramp and cool neutral values will be defined in `src/config/design-tokens.ts` after setup; do not scatter inferred hex values across components. Text contrast target is at least 4.5:1 and non-text UI contrast at least 3:1.

## Layout and spacing
- 4px spacing grid: 0, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 80, 96, 128.
- Dashboard max width 1280px; landing max width 1200px; reading width 720px; forms 480px.
- Sidebar 256px, collapsed 72px.
- Breakpoints 360/640/768/1024/1280/1536; 12/8/4-column grids; gutters 24px desktop and 16px mobile.
- Card padding 16/24px; section gap 32px in dashboard; landing sections 96px desktop/64px mobile.
- Control heights 32/40/48px; touch targets at least 44px.

## Shape, elevation and motion
- Radius: 6/8/12/16px and pill.
- Shadows: sm/md/lg, restrained.
- Icons: Lucide 16/20/24px.
- Motion: 150/200/300ms ease-out; respect `prefers-reduced-motion`.
- Layer scale: 0/10/20/30/40/50.

## Core components
Button, IconButton, Input, Textarea, Select, Combobox, DatePicker, Switch, Checkbox, Radio, Tabs, Badge, StatusPill, Card, StatCard, DataTable, EmptyState, ErrorState, Skeleton, Toast, ConfirmDialog, Drawer, Popover, Tooltip, Avatar/AvatarStack, Stepper, ProgressBar, Breadcrumb, PageHeader, FormField, FileUpload, RichTextLite, KanbanColumn/Card, ChartCard, KeyboardShortcutHint and UpgradeCard.

## Responsive and accessibility requirements
- 360px minimum viewport.
- Tables collapse to readable cards on small screens.
- Mobile workspace has five-item bottom navigation plus drawer.
- Keyboard access, visible focus, semantic labels, correct `aria-*`, skip link and live announcements.
- Status is never communicated by color alone.
- WCAG 2.1 AA target; automated axe tests on key pages.

## Showcase interpretation
The video also shows a workspace shell with a persistent left navigation, a small workspace identity card, grouped navigation sections, a context selector above the page title, and three-column brand cards. Preserve these patterns where they improve navigation, while simplifying long navigation groups and ensuring mobile behavior.
