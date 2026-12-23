# Web performance

Adapted from ECC `rules/web/performance.md` (MIT).

| Metric | Budget (75th percentile, mobile) |
|---|---|
| LCP | 2.5 s or less |
| INP | 200 ms or less |
| CLS | 0.1 or less |
| JavaScript of a sales page | 100 KB gzip or less |
| CSS of a sales page | 30 KB gzip or less |

1. Prerender sales pages. Ship no framework code that a static page does not need.
2. Images: `webp` or `avif`, set `width` and `height`, `loading="lazy"` below the fold, `fetchpriority="high"` for the hero image, `srcset` for sizes.
3. Fonts: self-hosted, subset, `font-display: swap`, preload only the first face.
4. Add no third-party script to a sales page. Analytics is Umami, self-hosted, loaded with `defer`.
5. Animate `transform` and `opacity` only.
6. Hashed assets in `_app/immutable/` get `Cache-Control: public, max-age=31536000, immutable`. HTML and API routes are not cached by Cloudflare.
7. Enable Brotli (Cloudflare and Traefik do).
8. Measure with Lighthouse in CI on the home page and the pricing page. A budget failure fails the check.
