---
name: platform-dev-init
description: "Run the platform /init action (./bin/dev/init) — start Docker Desktop first, then build/deps/DB"
---

# Platform Dev Init (`/init` action)

Run `./bin/dev/init` from the project root (ask the user for the path if not known).

## Prerequisite: Docker Desktop must be running

On this host Docker Desktop is a systemd user service, disabled by default.
`./bin/dev/init` fails immediately if the daemon socket is missing.

```bash
systemctl --user start docker-desktop
sleep 8
ls -la "$HOME/.docker/desktop/docker.sock"   # must exist
docker info | head -5                            # must show Server Version
```

`DOCKER_HOST=unix://$HOME/.docker/desktop/docker.sock` is typically exported
in the shell — do not unset it; the default docker context points there.

## Run init

```bash
cd <project-root> && ./bin/dev/init
```

- `./bin/dev/init` — incremental (reuses running containers, ~30s when UID matches)
- `./bin/dev/init --clean` — full rebuild: removes containers/volumes/images (~25+ min)

## What it does (3 phases)

1. Docker env — `docker compose --profile dev up -d --build`; skips build if php-dev
   is running with matching host UID.
2. Composer install — runs inside `php-dev` container.
3. Database setup — `./bin/dev/setup-database --force`: drops+creates `platform`
   and `platform_stats`, runs main + statistics migrations, loads fixtures, rebuilds
   search index, syncs project registrations.

## Verify

```bash
docker compose ps --format '{{.Service}}	{{.Status}}'
curl -s -o /dev/null -w 'dating:%{http_code}
' http://localhost:8083   # 200
curl -s -o /dev/null -w 'admin:%{http_code}
' http://localhost:8082    # 302 (auth redirect)
```

Apps: Dating 8083 · Admin 8082 · Partner 8081 · Entertainment 8080.
Credentials: admin@example.com / admin123 · user1-5@example.com / password.

## Notes

- All PHP/Composer commands run inside the `php-dev` container, never on host.
- Console commands need `--app-id` (e.g. `--app-id=dating`).
- Use custom migration commands, never `doctrine:migrations:migrate` directly.
