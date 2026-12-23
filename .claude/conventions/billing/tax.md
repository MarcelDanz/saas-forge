# Tax

1. Use Stripe Tax. Set the tax behavior of each price (`inclusive` or `exclusive`) as the intake decides. B2C prices in the EU are normally tax-inclusive.
2. Collect the billing address and the tax ID (VAT number) in Checkout (`tax_id_collection`, `billing_address_collection`).
3. A business customer in another EU country with a valid VAT number gets the reverse charge. Stripe Tax handles it when the registrations are set.
4. Register the tax in Stripe Tax for each place where the business must collect (the home country, and OSS for EU B2C sales). See `legal/eu/vat.md` and the file of the company country in `legal/countries/`.
5. Invoices and receipts come from Stripe. They carry the legal data of the company (set in the Stripe account at release, `release-gate`).
6. Test tax with the Stripe test cards and addresses of several countries.
