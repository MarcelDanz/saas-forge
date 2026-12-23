# Database security

1. The database is not reachable from the internet. Only the app container and the backup job reach it, on the Coolify network.
2. The connection uses a password from the secret store and TLS where the network is not private.
3. The app role has the least rights (`queries.md`). Migrations run with a separate role.
4. Encrypt backups. Store them off the VPS (Garage on another host, or a remote bucket). Test the restore before release.
5. Personal data: store only what the product needs. Know each personal column (`legal/eu/gdpr.md`). Export and delete work for it.
6. Never store card data. Stripe holds it. Store the Stripe IDs only.
7. Never log query parameters that hold personal data or secrets.
8. Hash tokens and reset codes before you store them.
