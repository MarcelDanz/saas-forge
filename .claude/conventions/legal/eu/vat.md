# VAT for digital services (EU)

The rate, the registration threshold, and the tax board of the company country are in `legal/countries/<cc>.md`.

1. SaaS is an electronically supplied service. For B2C sales to EU consumers the place of supply is the country of the customer. After EUR 10,000 of cross-border EU B2C sales a year, charge the VAT of the customer's country. Use the One-Stop Shop (OSS) to file all of it in the home country.
2. B2B sales to a business in another EU country with a valid VAT number: reverse charge, 0% on the invoice, with the customer's VAT number and the text "Reverse charge". Check the number with VIES.
3. Sales to customers outside the EU: usually outside the scope of EU VAT. Check each country.
4. Stripe Tax calculates and shows the tax, and reports what to file. Set it up at the release gate (`billing/tax.md`). Stripe Tax does not file for the business.
5. Invoices carry the data that the law requires: seller and buyer data, date, number, description, net, VAT rate and amount, total.
