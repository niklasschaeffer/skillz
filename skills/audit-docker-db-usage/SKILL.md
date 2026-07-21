---
name: audit-docker-db-usage
description: Audit which Docker containers on a host are configured to use or are actively connected to a specific PostgreSQL/database container.
---

# Audit Docker-to-Database Usage

Use when asked "is service X using database Y" or "which containers connect to this DB" on a Docker host.

## Procedure

1. **SSH access** — Identify the working SSH key/user combo. If the default key is accepted but denied, try alternate keys from `~/.ssh/` with `root` and common usernames. Use `IdentitiesOnly=yes` to avoid offering wrong keys and triggering "too many auth failures" disconnects.

2. **List containers** — `docker ps --format "{{.Names}}\t{{.Image}}\t{{.Status}}"` to see what's running.

3. **Inspect the target DB container**:
   - `docker inspect <db> --format "{{range .Config.Env}}{{println .}}{{end}}"` — get `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, and note `POSTGRES_DB` may differ from the container name.
   - `docker inspect <db> --format "{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}"` — get the container IP.
   - `docker port <db>` — get host port mapping (may be non-standard, e.g., 5432→5433).

4. **Env var scan** — For every running container, dump env vars and grep for: the DB container IP, container name, host port, and `POSTGRES|PG_|DATABASE_URL|DB_HOST|DB_PASSWORD|DB_USERNAME|DB_NAME|DB_PORT|PGHOST|PGUSER`. Exclude the DB container itself and `HOST_CONTAINERNAME` false positives. Use word-boundary matching for short DB names (e.g., `cal` matches `local` in PATH — use `grep -iwE` or match `POSTGRES_DB=cal` specifically).

5. **Network inspection** — `docker network ls` then inspect each network to see which containers share a network with the DB container. Containers on different networks cannot reach each other by container IP.

6. **Config files** — For containers that use config files instead of env vars (Forgejo/Gitea `app.ini`, paperless `paperless.conf`, etc.), `docker exec` and `cat` the config to check the DB section.

7. **Active connections** — Check two levels:
   - Inside the DB: `docker exec <db> psql -U <user> -d <db> -c "SELECT pid, usename, datname, client_addr, application_name, state FROM pg_stat_activity WHERE datname IS NOT NULL;"`
   - On the host: `ss -tnp | grep <port>` for both the container port and the host-mapped port.
   - Also list databases: `psql -c "\l"` — a shared PG instance may host many databases for services on other hosts.

8. **Stopped containers** — `docker ps -a --filter "status=exited"` — a stopped container may still be configured to use the DB.

9. **Unraid templates** (if host is Unraid) — `grep -rl "<db_name>\|<db_ip>" /boot/config/plugins/dockerMan/templates-user/` to find template XMLs that reference the DB, including stopped/removed containers.

## Key Gotchas

- A PostgreSQL container named `PostgreSQL_Immich` may host databases for many services, not just Immich — always run `\l`.
- The host port mapping may differ from the container port (5432→5433) — check `docker port`.
- `grep -iE "cal"` matches `local` in every PATH — use precise patterns for short DB names.
- Env vars are the most common config method, but some apps (Forgejo, paperless) use config files instead.
- Zero active connections doesn't mean "not configured to use" — the service may simply be idle. Check both config and connections.
