---
name: coolify-docker-volume-migration
description: Move Docker AND containerd data-root plus service volumes to a mounted cloud volume on a Coolify-managed server
---

# Move Docker Data to Mounted Volume (Coolify/Hetzner)

## When to Use
Server root disk is full, Docker can't pull new images. A new cloud volume is mounted and needs to hold Docker's data.

## Prerequisites
- SSH access to the server (Coolify's private key: `~/.ssh/coolify.private.pem`)
- A mounted volume (e.g., Hetzner cloud volume at `/mnt/HC_Volume_*`)
- Volume in `/etc/fstab` with `nofail` option
- **Volume must be large enough for BOTH Docker AND containerd data** — check sizes first!

## CRITICAL: Docker Uses TWO Data Directories

Docker delegates to `containerd` for image layer storage. They have **separate** data directories:

| Component | Default path | What it holds |
|---|---|---|
| Docker | `/var/lib/docker` | Volumes, containers, networks |
| Containerd | `/var/lib/containerd` | Image snapshots, content blobs (often LARGER than docker) |

**You MUST move both.** Moving only `/var/lib/docker` (via `daemon.json` `data-root`) leaves containerd's snapshots on root disk. The error `failed to extract layer ... no space left on device` at `/var/lib/containerd/io.containerd.snapshotter.v1.overlayfs/` means containerd is still on root.

### Check sizes before starting
```bash
du -sh /var/lib/docker /var/lib/containerd
df -h /mnt/VOLUME  # ensure volume has space for BOTH
```
If the volume is too small, resize it in Hetzner Cloud first, then `resize2fs /dev/sdb` on the server.

## Step 1: Diagnose
```bash
ssh -i ~/.ssh/coolify.private.pem root@SERVER 'bash -s' <<'EOF'
df -hT | grep -vE 'tmpfs|overlay'
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT,FSTYPE
docker info 2>/dev/null | grep -E 'Docker Root Dir|Storage Driver'
du -sh /var/lib/docker /var/lib/containerd
du -sh /var/lib/containerd/*/  | sort -rh | head
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'
docker system df
cat /etc/docker/daemon.json
grep -n 'root\|state' /etc/containerd/config.toml
docker inspect --format '{{.Name}} restart={{.HostConfig.RestartPolicy.Name}}' $(docker ps -q)
EOF
```

## Step 2: Move Docker Data-Root
```bash
ssh -i KEY root@SERVER 'bash -s' <<'EOF'
set -e
systemctl stop docker docker.socket
mkdir -p /mnt/VOLUME/docker
rsync -aHAX /var/lib/docker/ /mnt/VOLUME/docker/
find /var/lib/docker -type f | wc -l
find /mnt/VOLUME/docker -type f | wc -l
cp /etc/docker/daemon.json /etc/docker/daemon.json.bak
cat > /etc/docker/daemon.json <<'JSON'
{
  "data-root": "/mnt/VOLUME/docker",
  "log-driver": "json-file",
  "log-opts": {"max-size": "10m", "max-file": "3"}
}
JSON
EOF
```

## Step 3: Move Containerd Data-Root

```bash
ssh -i KEY root@SERVER 'bash -s' <<'EOF'
set -e
# containerd already stopped with docker, but stop explicitly
systemctl stop containerd
mkdir -p /mnt/VOLUME/containerd
rsync -aHAX /var/lib/containerd/ /mnt/VOLUME/containerd/
find /var/lib/containerd -type f | wc -l
find /mnt/VOLUME/containerd -type f | wc -l
# Backup and configure new root
cp /etc/containerd/config.toml /etc/containerd/config.toml.bak
# Uncomment/set the root line
sed -i 's|^#root = "/var/lib/containerd"|root = "/mnt/VOLUME/containerd"|' /etc/containerd/config.toml
# Also set state to stay on root (it's runtime sockets, small)
grep '^root' /etc/containerd/config.toml
EOF
```

## Step 4: Start Everything and Verify
```bash
ssh -i KEY root@SERVER 'bash -s' <<'EOF'
set -e
systemctl start containerd
sleep 2
systemctl start docker
sleep 5
echo "containerd: $(systemctl is-active containerd)"
echo "docker: $(systemctl is-active docker)"
docker info | grep 'Docker Root Dir'
docker ps --format 'table {{.Names}}\t{{.Status}}'
# Restart sentinel if needed (restart: no policy)
docker start coolify-sentinel 2>/dev/null
# Free old space
rm -rf /var/lib/docker/*
rm -rf /var/lib/containerd/*
df -hT / /mnt/VOLUME
EOF
```

## Step 5: Convert Docker Named Volumes to Bind Mounts

### Problem
Coolify service storages are read-only via the storages API ("managed by docker-compose or service definition"). Editing the compose file directly on the server gets overwritten on deploy.

### Solution
Update the service via Coolify MCP with `docker_compose_raw` containing bind mounts:

1. Read the current compose from the server: `/data/coolify/services/SERVICE_UUID/docker-compose.yml`
2. Replace named volume mounts with bind mounts:
   - `jzrkqv386oj11561a9mwbwut_homeollama:/root/.ollama` → `/mnt/VOLUME/data/ollama:/root/.ollama`
3. Remove the top-level `volumes:` section
4. Copy data from old Docker volumes to bind mount dirs BEFORE deploying
5. Submit via `mcp__coolify_service` with `action: 'update'`, `docker_compose_raw: '...'`, `instant_deploy: true`
6. Verify: `docker inspect --format '{{range .Mounts}}{{.Type}} {{.Source}} -> {{.Destination}}{{println}}{{end}}' CONTAINER`
7. Remove orphaned Docker volumes: `docker volume rm OLD_VOLUME_NAMES`

### Key Insight
The `mcp__coolify_storages` API returns "read-only" for service-managed storages. You MUST update the service's `docker_compose_raw` via `mcp__coolify_service` update, not the storages API.

## Verification
- All containers `healthy`
- `docker info | grep 'Docker Root Dir'` shows new path
- `grep '^root' /etc/containerd/config.toml` shows new path
- `docker inspect` shows `bind` mounts, not `volume` mounts
- `df -hT` shows root disk freed
- `docker pull alpine:latest` works (the original problem)
- Volume in fstab with `nofail` for boot persistence

## Gotchas
- **Move BOTH /var/lib/docker AND /var/lib/containerd** — containerd stores image layers separately and is often larger
- **Volume size**: containerd alone can be 20G+; ensure the volume is large enough or resize it first
- SSH rate-limiting: use single heredoc sessions, not parallel SSH calls
- `du -sh /var/lib/docker` may show inflated size due to overlayfs; actual data is smaller
- `coolify-sentinel` has `restart: no` policy — start it manually after Docker restart
- Orphaned Docker named volumes still consume space until removed
- Always backup daemon.json, config.toml, and compose before changes
- After resizing a Hetzner volume, run `resize2fs /dev/sdb` on the server to grow the filesystem
