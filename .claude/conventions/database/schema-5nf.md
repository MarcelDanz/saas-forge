# Schema design: fifth normal form

Every schema is in fifth normal form (5NF). A table is in 5NF when each join dependency in it follows from its candidate keys.

## Checklist (walk it for each new or changed table)

1. **1NF.** Each column holds one atomic value. No list in a column. No repeating column group (`phone1`, `phone2`).
2. **2NF and 3NF.** Each non-key column depends on the whole key and on nothing but the key. A fact that depends on another column moves to its own table (for example the plan name of a price).
3. **BCNF.** Each determinant is a candidate key.
4. **4NF.** One table never holds two independent many-to-many facts about the same key (for example the languages and the skills of a user). Use one table for each fact.
5. **5NF.** If a table of three or more columns can be rebuilt without loss by joining smaller tables, and the smaller tables carry the same facts, split it. Ask: "Is each combination a fact of its own, or does it follow from pairs?" Example: `(supplier, part, project)` when each pair is independent becomes `(supplier, part)`, `(part, project)`, `(supplier, project)`.
6. Each fact is stored once. A derived value (a total, a count, an entitlement) is computed or kept in a view. A cache column needs an ADR.

## Rules

- Each table has a primary key. Use `uuid` or `bigint identity`. Natural keys only when they never change.
- Each relation is a foreign key with an explicit `ON DELETE`.
- Use `NOT NULL`, `UNIQUE`, and `CHECK` for each rule that the data has. Do not use a nullable column. An optional attribute is its own table, with a row only when the value exists. Code that reads the data then gets complete rows (`rust/data-oriented.md`).
- Use enum tables or `CHECK` lists for states. Not free text.
- Money: integer of the smallest unit and a currency code. Time: `timestamptz` in UTC.
- Names: singular `snake_case` table names, `<table>_id` foreign keys.
- A table that copies the state of an external system (the `subscription` table that mirrors Stripe) is a cache (checklist 6). It needs an ADR. Only the webhook handler writes it.
- An ID from an external system (`stripe_customer_id`) is its own table (`user_stripe_customer(user_id, stripe_customer_id)`), with a row only when the user has one.

## Exceptions

The only exception class is a raw log of an external payload (for example a Stripe webhook event stored as `jsonb` for audit and replay). The log table is append-only and no code reads facts from it. Each exception needs an ADR from `tech-lead`. `database-reviewer` rejects any other violation.
