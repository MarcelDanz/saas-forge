# AIO, AEO, and GEO

Goal: AI search tools and answer engines find, understand, and cite the product. These rules come from research and from SEO practice. No rule here is a proven ranking factor. Check the current state before you rely on one.

1. **Answer first.** Each page starts with a direct, quotable answer: what the product is, who it is for, what it costs. 40 to 60 words.
2. **Plain facts.** Put the facts in HTML text, not in images or scripts. Keep the name, the description, the plans, and the prices the same on every page and on every site that lists the product.
3. **Structure.** Use clear headings, short paragraphs, lists, and tables. Phrase `h2` headings as the questions that people ask.
4. **FAQ.** A real FAQ section with `FAQPage` markup (`web/seo.md`).
5. **Entity data.** `Organization` and `SoftwareApplication` JSON-LD with `name`, `description`, `url`, `sameAs` (official profiles), and `offers`.
6. **Freshness.** Show the update date. Set `dateModified` in the markup. Keep the pricing and feature pages current.
7. **Citations.** Give the source of each claim of fact. Use real numbers that the user gave.
8. **Crawlers.** The user decides which AI crawlers to allow. Default: allow search and answer crawlers (`OAI-SearchBot`, `PerplexityBot`, `Googlebot`, `bingbot`, `ClaudeBot`). Allow or block the training crawlers (`GPTBot`, `Google-Extended`, `CCBot`) as the user decides. Write the rules in `robots.txt`. Make sure that Cloudflare bot settings do not block the allowed crawlers.
9. **`llms.txt`.** Optional. No evidence of an effect yet. Add it only if a research check shows that tools use it.
10. **Speed and rendering.** Prerender the content. A crawler that does not run JavaScript sees the full text.
11. **Check.** Ask 5 or more AI tools the questions of the target audience. Note whether the product is named and what is said. Save the result in `reports/aio-<date>.md`.
