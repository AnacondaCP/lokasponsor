# Document Design

## Shared page system
- A4 default; Letter optional.
- Margins: top 25mm, bottom 22mm, left 22mm, right 20mm; cover may vary.
- 12-column grid, 5mm gutter, 5mm baseline and 2.5mm spacing increments.
- Header: organization logo left, document title right, muted 8.5pt with hairline.
- Footer: “Dibuat dengan LokaSponsor” left, “Halaman X dari Y” right.
- Cover has no running header/footer.

## Typography and pagination
- Cover title 34–42pt; H1 24pt; H2 16pt; H3 12pt; body 10.5pt with 1.5 line-height; captions/table 8.5–9pt.
- Embed/subset PDF fonts; use safe DOCX fonts (Calibri/Georgia/Arial) configured per template.
- Avoid orphan headings and widow/orphan lines; repeat table headers; prevent row splitting; keep contents-page numbering accurate.

## Shared document components
Cover, table of contents, section divider, callout, metric card, sponsor package table, benefit table, timeline, simple bar/donut chart, testimonial, contact + QR, closing CTA and appendix. Images preserve aspect ratio, target at least 150dpi, have alt text and a fallback.

## Proposal templates

| Template | Character | Cover | Table/detail treatment |
|---|---|---|---|
| Minimalis | Clean, generous white space | Large top-left title, small logo | Hairlines, no fill |
| Korporat | Formal, confident | Half-page solid color block | Primary table header, subtle zebra |
| Kreatif | Bold, expressive | Geometric forms, contrasting color | Rounded corners, colored labels |
| Event/Festival | Energetic, poster-like | Full pattern with overlay and large type | Ticket-like package cards |
| Startup | Modern, technology-led | Soft gradient and dot grid | Rounded cards, tier badges |
| Elegan/Editorial | Magazine, serif | Large serif title and hairline | Minimal tables, editorial page numbers |
| Komunitas/Grassroots | Warm, friendly | Illustration/texture and earth colors | People/hand icons, soft cards |
| Olahraga/Esports | Dynamic, intense | Diagonal forms, dark + neon | Bold tables, score-like numerals |

## Other documents
- Invoice: one page, `LS-YYYYMM-0001`, tax, status and payment summary.
- Analytics report: executive summary, KPIs, charts, tables and methodology.
- Deal-room approval certificate: document hash, approver, timestamp, IP hash, consent statement and verification QR.
- Media kit PDF: 2–4 visual-first pages.

## Rendering architecture
Proposal content maps to a neutral `DocumentModel`; DOCX and PDF renderers consume the same model and theme configuration. Render through bounded jobs/routes, store artifacts with SHA-256, and issue short-lived signed download URLs.

## QA matrix
Snapshot each template with short/long content, long tables, diacritics/emoji, extreme/no logo. Verify page count, no clipped text, correct contents links/page numbers, embedded fonts and parseable DOCX. Correct brand colors to maintain at least 4.5:1 text contrast and grayscale legibility.
