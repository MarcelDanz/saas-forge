---
name: ui-demo
description: Use this skill when you record a demo video of the web app or the sales page with Playwright. It gives the three phases and the recording rules.
---

# UI-DEMO

Adapted from ECC `ui-demo` (MIT). A demo video shows the product doing its one job. Every demo has three phases: discover, rehearse, record. Never record first.

## 1. Discover

Open each page of the flow. List the interactive elements: tag, type, name, placeholder, text, role. Write a field map of each page. Do not assume that a field is an `<input>`. A select has option values and texts. A button label is exact.

## 2. Rehearse

Run all steps without recording. Wrap each locator in a helper that fails loudly with the label and the selector. Fix every selector first. Use test data from the seed. Never use real customer data.

## 3. Record

- Playwright video: `recordVideo` with size 1280 x 720. Output: WebM in `reports/demo/`.
- Show a cursor overlay. Move the mouse in a curve. Pause 600 to 1200 ms after each step so a viewer can read.
- Type at a human speed. Scroll smoothly.
- Tell one story: the problem, the one action, the result. 30 to 60 seconds.
- Show no secret, no personal data, and no error toast that the story does not need.
- Convert to MP4 with `ffmpeg` only if the user asks.

The demo uses the same data as the e2e tests, in test mode of Stripe.
