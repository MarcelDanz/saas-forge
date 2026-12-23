# Stripe webhooks

1. One route: `POST /api/stripe/webhook`. Read the raw body. Verify the `Stripe-Signature` header with the signing secret (`stripe.webhooks.constructEvent`). Reject a bad or missing signature with 400. Never parse the body before the check.
2. Reject events that are older than the tolerance (the library default, 5 minutes).
3. Be idempotent: store `event.id` in the table `stripe_event` (rule 8) with a unique key. If it exists, return 200 and do nothing.
4. Handle at least: `checkout.session.completed`, `customer.subscription.created`, `customer.subscription.updated`, `customer.subscription.deleted`, `invoice.paid`, `invoice.payment_failed`, `customer.subscription.trial_will_end`.
5. Do the work in one database transaction. Return 200 quickly. Do slow work (emails) after, in a job.
6. Events can arrive out of order. Fetch the current object from Stripe when the order matters, or compare `created`.
7. Return 5xx only for a real failure that a retry can fix.
8. Keep the raw event in the append-only table `stripe_event(event_id, received_at, payload jsonb)`. It is the idempotency table and the audit log, and it is the one 5NF exception class (ADR). Code reads only `event_id` from it. Facts come from the payload through the handler into the normal tables.
9. Test with the Stripe CLI (`stripe listen`, `stripe trigger`) and with signed fixture payloads in integration tests.
10. Insert the event id in `stripe_event` with `INSERT ... ON CONFLICT DO NOTHING` inside the same transaction as the change. If no row was inserted, return 200 and stop. Never read first and write later.
11. Reject an event with the wrong `livemode` for the environment.
12. Handle `charge.dispute.created` and `charge.dispute.closed`: mark the subscription, tell the user, and tell the owner.
13. Keep only the fields that the app needs from the payload. Delete the raw payload after 90 days. The delete of a user removes or anonymises the rows with the user data.
