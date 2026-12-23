# GDPR

The authority and the retention periods of the company country are in `legal/countries/<cc>.md`.

1. **Records.** Keep a list of the personal data that the product holds: what, why, legal basis, where, how long, who processes it. Save it in `lore/legal/DATA.md`.
2. **Legal basis.** Contract (account, billing), legal duty (invoices), legitimate interest (security, basic analytics without cookies), consent (marketing email, non-essential cookies).
3. **Processors.** Name them in the privacy policy: Stripe (payments), Mailgun (email, EU region), Cloudflare (CDN and security), the VPS host. Sign each data processing agreement (DPA) that the provider offers.
4. **Rights.** Access, export (JSON), correction, deletion, objection. The account page has "Export my data" and "Delete my account". Deletion removes personal data. Data that the law requires (invoices) stays for the legal period of the country.
5. **Minimize.** Collect only what a feature needs. No tracking pixels. Umami is cookie-less.
6. **Transfers.** Data goes outside the EU only to providers with a valid mechanism (adequacy decision or standard contractual clauses). Cloudflare and Stripe are US companies: use their DPA and the EU-US Data Privacy Framework.
7. **Breach.** Tell the authority within 72 hours of a personal data breach that risks people. Write the steps in `lore/legal/BREACH.md`.
8. **Privacy policy.** Plain words. Lists the data, the purposes, the bases, the processors, the retention, the rights, and the contact. One version for each language.
9. **Children.** The product states a minimum age (16 by default unless the ADR says else).
