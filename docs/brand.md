# ShipFrame brand

The mark is a **ship inside a frame**: viewfinder corners around a sailboat, on
an indigo→cyan tile. It reads as the name — ship the work, inside a disciplined
frame.

| File | Use |
|---|---|
| [`shipframe-mark.svg`](assets/brand/shipframe-mark.svg) | App icon, avatars, headers (≥ 24 px) |
| [`shipframe-favicon.svg`](assets/brand/shipframe-favicon.svg) | Small sizes (≤ 24 px): ship only, no frame corners |
| [`shipframe-lockup.svg`](assets/brand/shipframe-lockup.svg) | Mark + wordmark on light backgrounds |
| [`shipframe-lockup-dark.svg`](assets/brand/shipframe-lockup-dark.svg) | Mark + wordmark on dark backgrounds |
| [`shipframe-lockup-universal.svg`](assets/brand/shipframe-lockup-universal.svg) | Mark + wordmark when the background is unknown (README, npm): both words in brand colors |
| [`shipframe-icon-512.png`](assets/brand/shipframe-icon-512.png) | Opaque 512 px icon for plugin directories and marketplaces |
| [`shipframe-social.png`](assets/brand/shipframe-social.png) | 1200×630 social preview (GitHub, Open Graph) |

The wordmark is Inter Bold, outlined to paths so it renders the same everywhere;
*Ship* uses the text color and *Frame* the brand gradient.

## Colors

| Token | Hex |
|---|---|
| Indigo 400 | `#818cf8` |
| Indigo 500 (primary) | `#6366f1` |
| Cyan 400 | `#22d3ee` |
| Ink (text on light) | `#151c2d` |
| Night (dark background) | `#070a14` |

## Do and don't

- Keep clear space around the mark of at least a quarter of its width.
- Use the favicon variant below 24 px; the frame corners blur at that size.
- On GitHub, don't switch lockups with `<picture>` + `prefers-color-scheme`: it follows the OS theme, not GitHub's, and can put white text on white. Use the universal lockup.
- Don't recolor the tile, stretch the mark, or set the wordmark in another font.

The website copies live in `landing-shipframe/public/brand/` and must stay in sync.
