# Refunds and cancellation

1. The user cancels in the billing portal or in the app without a support request. Cancel at the period end by default. The `canceled` state follows `entitlements.md` rule 8.
2. State the refund policy in the terms and on the pricing page (`lore/copy/`). Follow the consumer law of the company country (`legal/countries/<cc>.md`): withdrawal right for digital services in the EU.
3. A refund is made by a person in the Stripe dashboard (or a back-office action with a log). The app never refunds on its own.
4. The webhook `charge.refunded` and `customer.subscription.deleted` update the local state. A refund does not delete user data (`entitlements.md` rule 7).
5. After a refund, send the user a plain email with the amount and the time that the bank needs.
6. A dispute (`charge.dispute.created`) creates an alert for the owner. Give Stripe the evidence within the deadline.
7. Test the cancel and the refund paths with Stripe test clocks and test cards.
