# WSL Ubuntu + Docker: Developer Starter Project

A hands‑on guide (and reference) for building and running Docker‑based dev environments on **Windows 11 + WSL2 (Ubuntu)** — with or without Docker Desktop. Includes quick start steps, deeper notes on file systems, networking, volumes, performance tuning, VS Code dev containers, and common troubleshooting.

---

## Contents

- [Why WSL + Docker](#why-wsl--docker)
- [Prereqs](#prereqs)
- [Install & Configure WSL](#install--configure-wsl)
- [Choose Your Docker Path](#choose-your-docker-path)
  - [Option A: Docker Desktop (simplest)](#option-a-docker-desktop-simplest)
  - [Option B: Native Docker Engine *inside* WSL](#option-b-native-docker-engine-inside-wsl)
- [VS Code Integration](#vs-code-integration)
- [Project Structure](#project-structure)
- [Quickstart (Hello Containers)](#quickstart-hello-containers)
- [docker-compose Example](#docker-compose-example)
- [Volumes & File System Performance](#volumes--file-system-performance)
- [Networking in WSL + Docker](#networking-in-wsl--docker)
- [GPU / CUDA (optional)](#gpu--cuda-optional)
- [Dev Containers (optional)](#dev-containers-optional)
- [Cheat Sheet](#cheat-sheet)
- [Troubleshooting](#troubleshooting)
- [.wslconfig & wsl.conf Examples](#wslconfig--wslconf-examples)
- [References](#references)

---

## Why WSL + Docker

- Near‑native Linux dev experience on Windows.
- Faster file I/O vs classic Hyper‑V VMs when you keep code on the **Linux side**.
- Seamless tooling: VS Code Remote (WSL), Git, Python/Node/Java/.NET, Docker, Kubernetes, etc.
- Choice of Docker stack:
  - *Docker Desktop* (best UX, Kubernetes toggle, easy updates).
  - *Native Docker Engine in WSL* (lightweight, Desktop‑free).

---

## Prereqs

- Windows 11 with **WSL2** support enabled.
- Admin PowerShell.
- Internet access for package installs.
- (Optional) **VS Code** + “Remote Development” extensions.

---

## Install & Configure WSL

**In Admin PowerShell:**

```powershell
wsl --install -d Ubuntu
# If you already have WSL:
wsl --update
wsl --set-default-version 2
wsl --list --online
wsl --list --verbose
```

**Inside Ubuntu (first run):** create a UNIX user and password.

**Enable systemd in WSL (recommended for services like Docker):**

```bash
sudo nano /etc/wsl.conf
```

Add:
```ini
[boot]
systemd=true
```

Back in Windows:
```powershell
wsl --shutdown
# Launch Ubuntu again from Start Menu
```

> Paths you’ll use often:
> - Windows → Linux files: `\\wsl$\Ubuntu\home\<you>\...`
> - Linux → Windows files: `/mnt/c/Users/<you>/...`

---

## Choose Your Docker Path

### Option A: Docker Desktop (simplest)

1. Install **Docker Desktop for Windows**.
2. In Settings → **General**: Use the WSL 2 based engine (enabled by default).
3. In Settings → **Resources → WSL Integration**: enable your Ubuntu distro.
4. In Ubuntu shell, confirm:
   ```bash
   docker version
   docker run hello-world
   ```

**Pros:** GUI, Kubernetes toggle, easy updates.  
**Cons:** Background services + license for large orgs.

---

### Option B: Native Docker Engine *inside* WSL

> Do this **instead of** Docker Desktop. Great for a lightweight setup.

```bash
# Inside Ubuntu
sudo apt-get update
# Option 1: Ubuntu's docker.io (stable & quick)
sudo apt-get install -y docker.io docker-compose-plugin
# Option 2 (optional): Official Docker repo for newer engine
# sudo apt-get install -y ca-certificates curl gnupg lsb-release
# sudo install -m 0755 -d /etc/apt/keyrings
# curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
# echo \
#  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
#  https://download.docker.com/linux/ubuntu \
#  $(. /etc/os-release && echo \"$VERSION_CODENAME\") stable" \
#  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
# sudo apt-get update && sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Enable and start Docker (requires systemd=true in /etc/wsl.conf)
sudo systemctl enable --now docker

# Add yourself to the docker group to avoid sudo
sudo usermod -aG docker $USER
newgrp docker

# Test
docker run hello-world
```

> If `systemctl` fails, ensure `systemd=true` in `/etc/wsl.conf` and run `wsl --shutdown` from Windows.

---

## VS Code Integration

- Install **VS Code** on Windows.
- Install **“WSL”** and **“Dev Containers”** extensions.
- Open your folder in WSL:
  - From Windows Explorer: `\\wsl$\Ubuntu\home\<you>\your-project`
  - In VS Code: `> Remote-WSL: New Window` → Open Folder
- Terminal in VS Code will be Linux (WSL).

---

## Project Structure

```
wsl-docker-starter
├─ src/
│  └─ web/            # sample web app (optional)
├─ compose/
│  └─ docker-compose.yml
├─ .devcontainer/     # optional dev container
│  └─ devcontainer.json
├─ .env.example
├─ Makefile
└─ README.md
```

---

## Quickstart (Hello Containers)

```bash
# Inside project root in WSL (Ubuntu)
docker run --rm hello-world

# Try nginx and view from Windows browser at http://localhost:8080
docker run --rm -p 8080:80 nginx:alpine
```

**With Compose (see example below):**

```bash
cd compose
docker compose up -d
docker compose ps
docker compose logs -f
docker compose down -v
```

---

## docker-compose Example

```yaml
# compose/docker-compose.yml
services:
  web:
    image: nginx:alpine
    ports:
      - "8080:80"
    volumes:
      - ../src/web:/usr/share/nginx/html:ro
    restart: unless-stopped

  api:
    image: ghcr.io/hello-world:latest # replace with your API image
    environment:
      - ASPNETCORE_URLS=http://+:5000
    ports:
      - "5000:5000"
    depends_on:
      - db
    restart: unless-stopped

  db:
    image: postgres:16-alpine
    environment:
      - POSTGRES_USER=dev
      - POSTGRES_PASSWORD=devpw
      - POSTGRES_DB=appdb
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

Create a simple **index.html** in `src/web` to test nginx.

---

## Volumes & File System Performance

- **Best performance:** keep code and bind mounts on the **Linux side** (e.g., `/home/<you>/project`).
- Accessing Windows files from Linux (`/mnt/c/...`) is slower. Avoid mounting Windows paths into containers for hot‑reload heavy workloads.
- Named volumes (`volumes:`) live on the Linux side by default — fast & reliable.

**Bind mount tip:**  
`- ../src/web:/usr/share/nginx/html:ro` (Linux → Linux) is fast.  
`- /mnt/c/Users/you/src/web:/usr/share/nginx/html` is slower.

---

## Networking in WSL + Docker

- With Docker Desktop **or** native engine in WSL:
  - Publishing to `-p 8080:80` makes the app available at **http://localhost:8080** in Windows browsers.
- Containers can reach Windows at the WSL gateway: `host.docker.internal` usually works; if not, use the gateway IP (`ip route | awk '/default/ {print $3}'`).
- Inter‑container DNS: services can talk by their compose **service name** (`web`, `api`, `db`).

---

## GPU / CUDA (optional)

- Ensure **WSL2 + latest GPU driver** with WSL support.
- In Ubuntu, install CUDA toolkit or use `nvidia/cuda:12-runtime-ubuntu22.04` images.
- Verify:
  ```bash
  docker run --rm --gpus all nvidia/cuda:12-runtime-ubuntu22.04 nvidia-smi
  ```

---

## Dev Containers (optional)

`.devcontainer/devcontainer.json` (example):
```json
{
  "name": "WSL Docker Dev",
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
  "features": {
    "ghcr.io/devcontainers/features/docker-in-docker:2": {}
  },
  "remoteUser": "vscode",
  "postCreateCommand": "bash -lc 'uname -a && docker version || true'"
}
```

Open in VS Code → “Reopen in Container”. Great for reproducible dev environments.

---

## Cheat Sheet

```bash
## WSL
wsl --list --verbose        # List installed WSL distros with details
wsl --shutdown              # Shut down all running WSL instances
wsl --terminate Ubuntu      # Terminate the Ubuntu WSL instance only

## Docker
docker ps -a                # List all containers (running and stopped)
docker images               # List all local Docker images
docker build -t myapp:dev . # Build an image from Dockerfile in current dir
docker run --rm -it -p 8080:80 myapp:dev # Run container interactively, map port 8080
docker compose up -d        # Start all services in background (detached)
docker compose down -v      # Stop and remove containers, networks, and volumes
docker logs -f <container>  # Follow logs for a running container

## Exec & Inspect
docker exec -it <container> /bin/sh   # Open a shell inside a running container (use /bin/bash if available)
docker exec <container> ls /          # List root directory of container's file system
docker exec <container> cat /path/to/file # View contents of a file inside the container
docker logs <container>               # Show logs for a container (non-follow mode)

# Example: Inspect nginx container's file system and logs
docker exec -it nginx /bin/sh         # Open shell in nginx container
docker exec nginx ls /usr/share/nginx/html # List web root files in nginx container
docker logs nginx                     # Show nginx container logs

## Permissions
sudo usermod -aG docker $USER # Add your user to the docker group (no sudo needed)
newgrp docker                  # Apply new group membership in current shell

## Clean up
docker system prune -af        # Remove all unused containers, images, networks, and cache
docker volume ls               # List all Docker volumes
docker volume rm <name>        # Remove a specific Docker volume
```

---

## Troubleshooting

**`Cannot connect to the Docker daemon at unix:///var/run/docker.sock`**  
- Start service: `sudo systemctl start docker`
- Add to group: `sudo usermod -aG docker $USER && newgrp docker`

**`systemctl` not found or not working**  
- Ensure `/etc/wsl.conf` has `systemd=true`, then `wsl --shutdown` in Windows, reopen Ubuntu.

**Slow file I/O / hot reload lag**  
- Keep project files on Linux side (`\\wsl$\Ubuntu\home\...`), not under `/mnt/c` mounts.

**Ports not reachable from Windows**  
- Ensure you used `-p hostPort:containerPort`. Test with `curl http://localhost:<port>` from both WSL and Windows.

**DNS / network hiccups after sleep**  
- `wsl --shutdown` then reopen Ubuntu. Also try `sudo service networking restart` inside WSL.

**Clock drift causing TLS errors**  
- `sudo hwclock -s` (if available) or reopen WSL; Windows resyncs time.

---

## .wslconfig & wsl.conf Examples

**Windows (in `%UserProfile%\.wslconfig`)** — resource limits (optional):

```ini
[wsl2]
memory=8GB
processors=4
swap=2GB
localhostForwarding=true
```

**Ubuntu `/etc/wsl.conf`** — enable systemd, mount tweaks:

```ini
[boot]
systemd=true

[automount]
crossDistro=true
options="metadata,umask=22,fmask=11"
```

Apply changes: `wsl --shutdown` then relaunch Ubuntu.

---

## References

- Docker Desktop for Windows (WSL2 backend)
- Docker Engine on Ubuntu docs
- VS Code Remote – WSL
- Dev Containers spec / images
- NVIDIA Container Toolkit (for GPU)
