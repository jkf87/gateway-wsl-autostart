---
name: gateway-wsl-autostart
description: Configure reliable auto-start for OpenClaw Gateway on Windows + WSL2 (Ubuntu), including systemd user service setup, Windows login auto-launch of WSL, conflict recovery when manual gateway processes occupy the port, and validation checks. Use when gateway does not come up automatically after reboot/login.
---

# Gateway + WSL Auto-start

Use this workflow to make OpenClaw Gateway start automatically and reliably on Windows + WSL2.

## 1) Verify environment

Run:

```bash
grep '^PRETTY_NAME=' /etc/os-release
cat /etc/wsl.conf
```

Expect:
- Ubuntu distro is correct (example: Ubuntu 24.04.x)
- `/etc/wsl.conf` contains:

```ini
[boot]
systemd=true
```

If missing, add it and restart WSL from Windows:

```powershell
wsl --shutdown
```

## 2) Install/update systemd user unit for gateway

Create `~/.config/systemd/user/openclaw-gateway.service`:

```ini
[Unit]
Description=OpenClaw Gateway
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
Environment=PATH=/home/conanssam/.local/bin:/home/conanssam/bin:/home/conanssam/.volta/bin:/home/conanssam/.asdf/shims:/home/conanssam/.bun/bin:/home/conanssam/.nvm/current/bin:/home/conanssam/.fnm/current/bin:/home/conanssam/.local/share/pnpm:/home/conanssam/.npm-global/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
ExecStart=/home/conanssam/.npm-global/bin/openclaw gateway run --port 18789
Restart=always
RestartSec=5
WorkingDirectory=/home/conanssam

[Install]
WantedBy=default.target
```

Enable:

```bash
mkdir -p ~/.config/systemd/user
systemctl --user daemon-reload
systemctl --user enable --now openclaw-gateway.service
```

## 3) Prevent port-conflict restart loops

If logs show "port 18789 already in use" and service keeps restarting, stop manual processes and restart service:

```bash
pkill -f openclaw-gateway || true
systemctl --user restart openclaw-gateway.service
```

## 4) Ensure WSL starts at Windows login

Create `C:\Users\User\start-wsl-openclaw.cmd`:

```bat
@echo off
wsl.exe -d Ubuntu-24.04 -u conanssam -- bash -lc "systemctl --user start openclaw-gateway.service; exec bash"
```

Place this file (or shortcut) into startup folder:

```text
shell:startup
```

This guarantees WSL launches on login so user systemd services can run.

## 5) Validate end-to-end

Inside WSL:

```bash
systemctl --user is-enabled openclaw-gateway.service
systemctl --user is-active openclaw-gateway.service
ss -ltnp | grep 18789
openclaw gateway status
```

Healthy state:
- enabled + active
- 127.0.0.1:18789 listening
- `openclaw gateway status` shows runtime running and RPC probe ok

## 6) Troubleshooting quick map

- Dashboard unavailable right after login:
 - WSL likely not launched yet → verify startup script trigger.
- Service inactive but process listening on 18789:
 - manual process took port → kill manual process, restart user service.
- `openclaw gateway install` fails with systemctl checks:
 - write user unit manually as above and reload/enable with `systemctl --user`.
