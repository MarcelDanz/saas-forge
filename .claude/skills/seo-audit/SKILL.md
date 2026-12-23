---
name: seo-audit
description: Use this skill when you audit the sales pages for search and AI-search visibility: SEO, AIO, AEO, and GEO. It gives the checklist and the report format.
reads: [.claude/conventions/web/seo.md, .claude/conventions/web/aio-geo.md]
---

# SEO-AUDIT

Adapted from ECC `seo` (MIT). Fix technical blockers before content. One page has one primary search intent.

## Steps

1. List the public URLs of `apps/web` (the sitemap and the marketing routes).
2. For each URL check the items of `web/seo.md` (crawl, index, titles, descriptions, headings, canonical, hreflang, structured data, internal links, Core Web Vitals).
3. For each URL check the items of `web/aio-geo.md` (answer-first content, FAQ markup, entity facts, AI crawler rules, citations).
4. Run the checks with the real pages: `curl -s <url>` for the HTML, and the LCP and CLS numbers from `smoke-test` when available.
5. Report.

## Report

```text
URL /pricing
1. [high] no canonical tag. Fix: add <link rel="canonical"> in the page head.
2. [medium] title has 74 characters. Fix: shorten to 60 characters or less.
```

List each finding with the URL, the criticality, and a fix that fits in one change. Do not write marketing copy here. Report copy findings to `copywriter`.
