@echo off
wsl.exe -d Ubuntu-24.04 -u conanssam -- bash -lc "systemctl --user start openclaw-gateway.service; exec bash"
