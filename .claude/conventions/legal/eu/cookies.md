# Cookies (EU)

The consent law of the company country is in `legal/countries/<cc>.md`.

1. Essential cookies need no consent: the session cookie, CSRF, language choice, the Cloudflare security cookies.
2. Analytics with Umami and no cookies needs no consent banner. Do not add Google Analytics or ad pixels without a consent banner.
3. If a non-essential cookie exists: show a notice before it is set. "Reject" is as easy as "Accept". Store the choice. Do not set the cookie before consent. Let the user change the choice later.
4. List each cookie in the cookie notice: name, purpose, duration, provider.
5. The default for the suite is no non-essential cookies, so no banner. Keep it that way unless the product needs one.
