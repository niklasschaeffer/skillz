---
name: docker-resource-diagnostic
description: Use when diagnosing performance issues, high resource usage, or bottlenecks in Docker containers and containerized applications
---

# Docker Resource Diagnostic

## Overview

Systematically diagnose resource bottlenecks in Docker containers using Docker-native tools and Linux/macOS system commands. Focus on container-level metrics first, then host-level if needed.

**Core principle:** Start with `docker stats` for container overview, drill down with specific tools based on symptoms.

## When to Use

**Use when:**
- Docker containers are running slowly or unresponsive
- High CPU, memory, or disk usage reported
- Need to identify which container is consuming resources
- Containerized application has performance degradation
- Network latency issues between containers
- Container crashes or OOM (Out of Memory) errors

**Don't use for:**
- Non-Docker applications (use system-resource-diagnostic instead)
- Docker daemon issues (check docker service status first)

## System Detection

Detect platform to use appropriate commands:

```bash
# Detect OS
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    PLATFORM="linux"
elif [[ "$OSTYPE" == "darwin"* ]]; then
    PLATFORM="macos"
else
    PLATFORM="unknown"
fi
```

## Quick Diagnostic Workflow

```
Step 1: Get container overview
Step 2: Identify resource-hungry container
Step 3: Drill down by resource type
Step 4: Check host system if needed
```

### Step 1: Container Overview

```bash
# Show all running containers with resource usage (live updating)
docker stats

# Show specific container stats
docker stats <container_name_or_id>

# Show stats for multiple containers
docker stats container1 container2 container3

# Show stats once (non-interactive)
docker stats --no-stream

# Show stats with format (parseable)
docker stats --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}"
```

**Key Metrics in docker stats:**
- `CPUPerc` - CPU percentage (container vs host capacity)
- `MemUsage/Limit` - Memory usage vs limit
- `MemPerc` - Percentage of memory limit used
- `NetIO` - Network I/O (RX/TX)
- `BlockIO` - Disk I/O (read/write)
- `PIDs` - Number of processes

### Step 2: Identify Problem Container

```bash
# Sort containers by CPU usage (highest first)
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}" | sort -k2 -hr

# Sort containers by memory usage
docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}" | sort -k2 -hr

# Find containers using swap (memory pressure indicator)
docker stats --no-stream --format "table {{.Name}}\t{{.MemPerc}}\t{{.MemUsage}}"
```

### Step 3: Deep Dive by Resource Type

#### CPU Bottlenecks

**Container-level:**
```bash
# Check container CPU usage over time
docker stats <container> --no-stream

# Inspect container CPU limits
docker inspect <container> | grep -A5 '"Cpu'

# Check if container is throttled
docker inspect <container> | grep -A10 '"CpuStats"'
```

**Host-level (if needed):**
```bash
# Linux: Check overall CPU and find process
mpstat -P ALL 1 3
top -bn1 | grep -E "(PID|%CPU)" | head -20

# macOS: Check CPU usage
 top -l 1 -n 20 -o cpu

# Find Docker process consuming CPU
ps aux | grep docker | grep -v grep
```

#### Memory Bottlenecks

**Container-level:**
```bash
# Detailed memory info
docker exec <container> cat /proc/meminfo 2>/dev/null || echo "procfs not available"

# Check memory limits and usage
docker inspect <container> | jq '.[0].HostConfig.Memory'
docker inspect <container> | jq '.[0].State.OOMKilled'

# Show memory stats
docker stats <container> --no-stream --format "{{.Name}}: {{.MemUsage}} / {{.MemPerc}}"
```

**Host-level (if needed):**
```bash
# Linux: Check system memory
free -h
vmstat 1 5

# macOS: Check memory
vm_stat
echo "Memory pressure:"
memory_pressure

# Check if host is swapping
# Linux:
swapon -s
cat /proc/swaps

# macOS:
sysctl vm.swapusage
```

#### Disk I/O Bottlenecks

**Container-level:**
```bash
# Check container disk usage
docker system df -v

# Check specific container layers
docker ps -s --filter "name=<container_name>"

# Monitor container disk I/O in real-time
# Note: BlockIO in docker stats includes cached data
```

**Host-level:**
```bash
# Linux: Check disk I/O
iostat -x 1 5
iotop -o -b -n 3  # Requires root

# macOS: Check disk I/O
 iostat -d -w 2 5

# Check disk space on Docker storage
df -h /var/lib/docker 2>/dev/null || df -h ~/Library/Containers/com.docker.docker 2>/dev/null || df -h
```

#### Network Bottlenecks

**Container-level:**
```bash
# Show container network usage
docker stats --format "table {{.Name}}\t{{.NetIO}}"

# Inspect network configuration
docker inspect <container> | jq '.[0].NetworkSettings'

# Check network mode
docker inspect <container> | grep NetworkMode
```

**Host-level:**
```bash
# Linux: Check network interfaces
sar -n DEV 1 3
iftop -t -s 10  # Requires root

# macOS: Check network
nettop -m route -n 10

# Show open connections
lsof -i -n | grep docker
```

### Step 4: Process-Level Diagnostics Inside Container

```bash
# Enter container and check processes
docker exec -it <container> sh -c "ps aux"

# Check specific process CPU/memory
docker exec <container> ps -eo pid,ppid,cmd,%mem,%cpu --sort=-%cpu | head -20

# Check file descriptors
docker exec <container> sh -c "ls /proc/*/fd 2>/dev/null | wc -l"
```

## Container-Specific Bottleneck Indicators

| Symptom | Likely Cause | Command to Verify |
|---------|--------------|-------------------|
| CPUPerc > 100% | CPU throttling (limit set) | `docker inspect <c> \| jq '.HostConfig.CpuQuota'` |
| MemPerc > 90% | Memory limit too low | `docker stats --format '{{.MemPerc}}'` |
| BlockIO high | Excessive disk writes | `docker stats --format '{{.BlockIO}}'` |
| PIDs growing | Fork bomb or leak | `docker stats --format '{{.PIDs}}'` |
| NetIO unbalanced | Network bottleneck | `docker stats --format '{{.NetIO}}'` |
| Container restarts | OOM or healthcheck fail | `docker ps --filter "restart=on-failure"` |

## Common Docker Performance Issues

### Memory Issues
```bash
# Check if container was OOM killed
docker inspect <container> | jq '.[0].State.OOMKilled'

# Check memory limits vs usage
docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}\t{{.MemPerc}}"

# Look for memory leaks (increasing over time)
watch -n 5 'docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}"'
```

### CPU Throttling
```bash
# Check CPU quota and period
docker inspect <container> | jq '.[0].HostConfig | {CpuQuota, CpuPeriod, CpuShares}'

# Calculate actual limit: CpuQuota / CpuPeriod = cores allowed
# Example: 100000/100000 = 1 core, 50000/100000 = 0.5 cores
```

### Disk Space Issues
```bash
# Clean up unused resources
docker system df
docker system prune -f
docker volume prune -f

# Check large containers
docker ps --format "{{.Names}}\t{{.Size}}" | sort -k2 -hr
```

## Platform-Specific Considerations

### Linux
- All Docker features fully supported
- `/proc` and `/sys` accessible for deep diagnostics
- Use `nsenter` for advanced container debugging
- Check cgroup limits: `cat /sys/fs/cgroup/memory/docker/<id>/memory.limit_in_bytes`

### macOS
- Docker Desktop runs Linux VM
- Some `/proc` info not directly accessible
- Use `docker run --privileged` for advanced debugging
- Check Docker Desktop resources in Preferences

## Quick Reference: Essential Commands

```bash
# Top consumers by resource
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" | sort -k2 -hr
docker stats --no-stream --format "table {{.Name}}\t{{.MemPerc}}\t{{.MemUsage}}" | sort -k2 -hr

# Container details
docker inspect <container> | jq '.[0] | {Name, State, HostConfig: {Memory, CpuQuota, CpuPeriod}}'

# Logs (for crashes)
docker logs --tail 100 <container>
docker logs --since 5m <container>

# Events (start/stop/oom)
docker events --filter event=oom --since 1h
```

## Red Flags - Stop and Investigate

- MemPerc consistently > 90%
- CPUPerc at limit with CpuQuota set
- Container restart count > 0
- OOMKilled = true
- BlockIO > 100 MB/s sustained
- PIDs count growing over time

## Host System Check (When Container Isn't the Issue)

If containers show low usage but application is slow:

```bash
# Linux
uptime
top -bn1
iostat -x 1 3
free -h

# macOS
 top -l 1 -s 0
vm_stat
 iostat -d -w 2 5
```

## Docker Compose Specific

```bash
# Check all services in compose file
docker-compose ps
docker-compose stats  # If available

# Resource usage by service
docker stats $(docker-compose ps -q)

# Logs for all services
docker-compose logs --tail 100
```
