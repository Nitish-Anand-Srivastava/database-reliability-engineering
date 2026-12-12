# WordPress.com Free Plan — Visual Implementation

This document records how the Database Reliability Engineering publication implements its visual system on WordPress.com Free without relying on paid sitewide CSS or Global Styles.

## Source of truth

The palette, typography, logo usage and graphic direction remain governed by [BRAND.md](../../BRAND.md). The approved visual palette is:

| Token | Value | Use |
|---|---|---|
| Midnight Navy | `#101B2D` | Hero surfaces and strong headings |
| Slate Navy | `#1D2B40` | Body text and secondary surfaces |
| Engineering Teal | `#0D9488` | Primary actions and links |
| Signal Blue | `#38BDF8` | Small labels and restrained highlights |
| Cloud White | `#F1F5F9` | Page canvas |
| Steel Grey | `#94A3B8` | Muted metadata |
| Card White | `#FFFFFF` | Reading and navigation cards |
| Border | `#CBD5E1` | Card and section boundaries |

## Free-plan constraint

WordPress.com Free preserves customizations made in the Styles panel but does not expose those sitewide style changes to visitors. The Additional CSS editor and per-block Additional CSS field are not included in the Free plan. A Custom CSS add-on may be purchased separately, but this implementation does not depend on it.

## Supported implementation pattern

Use native Gutenberg blocks and explicit inline styles in block markup for visual properties that must be visible to Free-plan visitors:

- Set background, text, border, radius and padding directly on the relevant Group or Column block.
- Use a dark navy hero with white title text and a small signal-blue eyebrow label.
- Use white cards on the cloud-white canvas, with a subtle steel border, 16px radius and 24px internal padding.
- Use teal for calls to action and links; avoid low-contrast yellow-on-white headings.
- Use featured-image blocks for article cards where posts have a featured image. Keep image ratios consistent (normally 16:9).
- Use the approved publication logo in the shared header and footer.
- Keep the header light and uncluttered; use a light footer when the approved logo variant has a white background.
- Use a three-column card grid for desktop directories and let native Columns blocks stack on smaller screens.
- Keep long-form reading content near 820px; allow navigation grids and card collections to use a wide area near 1240px.
- Use the `page-no-title` template for custom-hero pages whose content already contains the H1, preventing duplicate page titles.
- Use the single-post template for an approximately 820px reading column, with featured image, readable line height and wide tables/code only when needed.

## Pages covered by this implementation

- Homepage and Articles directory
- DBRE Fundamentals
- Database Platforms
- Engineering Practices
- Knowledge Archive
- Database Engineering Knowledge Hub
- Page, page-no-title, single-post and archive templates
- Shared header and footer template parts

## Guardrails

1. Do not rely on the Styles panel or Additional CSS for any visitor-facing requirement on the Free plan.
2. Do not insert a `<style>` block or JavaScript as a workaround for plan restrictions.
3. Keep layout and typography accessible: readable line length, sufficient contrast, clear heading hierarchy and comfortable spacing.
4. Do not fabricate platform logos. Reuse approved assets from the media library or add properly licensed official assets.
5. When the plan changes, the same tokens should be applied through Global Styles/CSS as a progressive enhancement, not as a competing design system.
