# VAT for digital services

Research notes. Verify at `https://www.emta.ee/en/business-client/taxes-and-payment/value-added-tax` before release. The user's accountant keeps the filing.

1. Standard VAT rate in Estonia: 24% from 1 July 2025.
2. An Estonian business must register for VAT when its taxable turnover in Estonia passes EUR 40,000 in a calendar year (registration within 3 business days after).
3. SaaS is an electronically supplied service. For B2C sales to EU consumers the place of supply is the country of the customer. After EUR 10,000 of cross-border EU B2C sales a year, charge the VAT of the customer's country. Use the One-Stop Shop (OSS) to file all of it in Estonia.
4. B2B sales to a business in another EU country with a valid VAT number: reverse charge, 0% on the invoice, with the customer's VAT number and the text "Reverse charge". Check the number with VIES.
5. Sales to customers outside the EU: usually outside the scope of EU VAT. Check each country.
6. Stripe Tax calculates and shows the tax, and reports what to file. Set it up at the release gate (`billing/tax.md`). Stripe Tax does not file for the business.
7. Invoices carry the data that the law requires: seller and buyer data, date, number, description, net, VAT rate and amount, total.
