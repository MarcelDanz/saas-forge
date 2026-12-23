# SEO checklist

Adapted from ECC `seo` (MIT). Fix technical blockers first. One page has one primary search intent.

## Crawl and index

- `robots.txt` allows the public pages. It blocks the app, the API, and the account pages.
- `sitemap.xml` lists the public URLs, with `lastmod`. Each locale is listed.
- No public page is `noindex` by accident. App pages are `noindex`.
- Each page has a self-referencing `<link rel="canonical">`.
- Redirect chains have at most 2 hops. Use 301 for moves.
- Multi-language: `hreflang` for each locale and `x-default`.

## On page

- `<title>`: 50 to 60 characters, the primary topic first, then the brand.
- Meta description: 120 to 160 characters, honest, with the main value.
- One `<h1>`. `h2` and `h3` follow the content structure.
- Descriptive link text. Descriptive `alt`.
- Open Graph and Twitter card tags with an image of 1200 x 630.

## Structured data (JSON-LD)

- Home: `Organization` and `WebSite`.
- Product pages: `SoftwareApplication` with `Offer`.
- Pricing: `Offer` for each plan with the real price.
- FAQ: `FAQPage` only when the page shows the same questions.
- Inner pages: `BreadcrumbList`.
- Validate the data. Never mark up content that the page does not show.

## Performance

Core Web Vitals budgets: `web/performance.md`.

## Keywords

Map one primary topic to one URL. Do not make two pages compete for one intent.
