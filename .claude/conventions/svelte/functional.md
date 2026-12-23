# Functional code (Svelte and TypeScript)

These rules apply to all Svelte and TypeScript code. Svelte 5 supports them: runes work in plain functions and in `.svelte.ts` modules.

## Rules

### 1. No `class` in app code

Use plain objects, functions, and modules. A library may force a class at the edge. Record it in a comment.

```ts
// Wrong
class Cart {
  items: Item[] = [];
  add(item: Item) { this.items.push(item); }
}

// Right
type Cart = { readonly items: readonly Item[] };
const addItem = (cart: Cart, item: Item): Cart => ({ items: [...cart.items, item] });
```

### 2. Logic is in plain `.ts` functions: data in, data out

Put them in `src/lib/core/` of the app, or in `packages/shared`. These are the "core folders". A component calls them and shows the result. A function does not read or write global state, the DOM, the clock, or random values. These come in as arguments.

```ts
// Wrong: reads the clock and a global
const isExpired = (s: Session) => s.expiresAt < Date.now() && !globalState.keepAlive;

// Right
const isExpired = (s: Session, now: number): boolean => s.expiresAt < now;
```

```svelte
<!-- Component: thin. It passes the data in and shows the result. -->
<script lang="ts">
  import { isExpired } from './session';
  let { session, now }: { session: Session; now: number } = $props();
</script>
{#if isExpired(session, now)}<p>{m.session_expired()}</p>{/if}
```

### 3. Do not change an argument. Return a new value. Mark parameters `readonly`.

```ts
// Wrong
function sortByPrice(items: Item[]) { items.sort((a, b) => a.price - b.price); }

// Right
const sortByPrice = (items: readonly Item[]): Item[] => [...items].sort((a, b) => a.price - b.price);
```

### 4. Data is plain. Use discriminated unions for kinds.

Match with `switch` on `kind`, and end with an exhaustive check.

```ts
type Payment =
  | { kind: 'card'; last4: string }
  | { kind: 'sepa'; iban: string };

const label = (p: Payment): string => {
  switch (p.kind) {
    case 'card': return `Card ${p.last4}`;
    case 'sepa': return `SEPA ${p.iban}`;
    default: return p satisfies never;   // a new kind is a compile error here
  }
};
```

### 5. No `null` and no `undefined` in the types of the core

Data is complete. The edge (a form, a `load` function, a hook, the URL, an API response) splits or parses the data before the call. `event.locals.user` is `User | null` in the hook. A guard at the edge throws a 401 for `null`, and the core gets a `User`. A Zod schema at the edge gives complete data. In the database, an optional attribute is its own table (`database/schema-5nf.md`).

```ts
// Wrong: the core branches on "is it there?"
const total = (prices: readonly (number | null)[]): number =>
  prices.reduce((sum, p) => sum + (p ?? 0), 0);

// Right: the core gets complete data
const total = (prices: readonly number[]): number => prices.reduce((sum, p) => sum + p, 0);

// Edge (a load function): split first
const rows = await db.items();                       // rows with a price and rows without
const prices = rows.map((r) => r.price);             // only complete data goes on
return { total: total(prices) };
```

### 6. Shared client state is a `.svelte.ts` module that exports functions and values

It does not export a class or an instance with methods. Use a module only in `apps/desktop` (a SPA). On the server, a module is shared between requests, so `apps/web` uses context (`svelte/state.md`).

```ts
// Wrong: cart.svelte.ts
export class CartStore { items = $state<Item[]>([]); add(i: Item) { this.items.push(i); } }
export const cart = new CartStore();

// Right: cart.svelte.ts
let items = $state.raw<readonly Item[]>([]);
export const getItems = () => items;
export const addToCart = (item: Item) => { items = [...items, item]; };
```

### 7. Large data uses `$state.raw` and is replaced as a whole

Small local state uses `$state`.

```ts
// Wrong: deep proxy on 10_000 rows, changed in place
let rows = $state<Row[]>(initial);
rows.push(newRow);

// Right
let rows = $state.raw<readonly Row[]>(initial);
rows = [...rows, newRow];
```

### 8. Prefer `map`, `filter`, `reduce`, and `for...of` on new values

Do not change an array or an object that came in.

```ts
// Wrong
const names: string[] = [];
for (let i = 0; i < users.length; i++) { if (users[i].active) names.push(users[i].name); }

// Right
const names = users.filter((u) => u.active).map((u) => u.name);
```

### 9. Prefer scalar values and flat shapes. Link with IDs.

```ts
// Wrong: nested objects
type Order = { id: string; customer: { id: string; address: { city: string } }; lines: Line[] };

// Right: flat rows that link by ID
type Order = { id: string; customerId: string };
type Line = { orderId: string; priceCents: number; qty: number };
```

### 10. Do not branch on a kind inside a loop over mixed items

Split the list by kind and call one function for each list.

```ts
// Wrong
for (const s of shapes) s.kind === 'circle' ? areaCircle(s) : areaSquare(s);

// Right
const circleAreas = circles.map(areaCircle);
const squareAreas = squares.map(areaSquare);
```

## Enforcement

- ESLint: `no-restricted-syntax` for `ClassDeclaration` and `ClassExpression`, `no-param-reassign` with `props: true`, `@typescript-eslint/prefer-readonly-parameter-types` for the core folders, and `@typescript-eslint/no-non-null-assertion`.

```js
// eslint.config.js
{
  rules: {
    'no-restricted-syntax': ['error',
      { selector: 'ClassDeclaration', message: 'No class. Use functions and plain data.' },
      { selector: 'ClassExpression', message: 'No class. Use functions and plain data.' }],
    'no-param-reassign': ['error', { props: true, ignorePropertyModificationsFor: ['event'] }], // hooks set event.locals
    '@typescript-eslint/no-non-null-assertion': 'error',
  },
},
{ files: ['apps/*/src/lib/core/**/*.ts', 'packages/shared/**/*.ts'], rules: { '@typescript-eslint/prefer-readonly-parameter-types': 'error' } },
```

- `svelte-review` reports each class, each changed argument, and each `null` or `undefined` in a core type. Each one means the code can be simpler.
