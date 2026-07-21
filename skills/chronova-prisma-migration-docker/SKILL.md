---
name: chronova-prisma-migration-docker
description: Apply Prisma schema changes when Docker Compose uses sync+restart (not volume mounts) for the prisma directory
---

# Chronova Prisma Migration via Docker

## Problem
Docker Compose watch actions (`sync+restart`) are one-way host→container syncs. `npx prisma migrate dev` inside the container creates migration files that don't persist to the host filesystem.

## Procedure

1. Edit `prisma/schema.prisma` on the host
2. Run `npx prisma generate` on the host to update the Prisma client
3. Create the migration directory and SQL file manually:
   ```bash
   mkdir -p prisma/migrations/<timestamp>_<name>
   # Write migration.sql matching Prisma's format (-- CreateTable, -- CreateIndex, -- AddForeignKey, -- AlterTable)
   ```
4. Apply SQL directly to the database:
   ```bash
   docker compose exec -T db psql -U chronova -d chronova -c "$(cat prisma/migrations/<dir>/migration.sql)"
   ```
5. Record the migration in Prisma's tracking table:
   ```bash
   docker compose exec -T db psql -U chronova -d chronova -c "INSERT INTO _prisma_migrations (id, checksum, migration_name, finished_at, started_at, applied_steps_count) VALUES (gen_random_uuid(), '', '<migration_name>', now(), now(), 1);"
   ```
6. Verify: `docker compose exec -T db psql -U chronova -d chronova -c "\d <table>"`

## Port conflicts
Other Docker projects may occupy ports 6379 (Redis), 1025 (Mailpit). Stop them first:
```bash
docker ps --format '{{.Names}} {{.Ports}}' | grep -E '6379|1025'
docker stop <conflicting_container>
```

## Verification
- `npx prisma generate` on host updates `node_modules/.prisma/client`
- Check generated client: `grep -c '<model_name>' node_modules/.prisma/client/index.d.ts`
- Confirm DB tables: `docker compose exec -T db psql -U chronova -d chronova -c "\d <table>"`
