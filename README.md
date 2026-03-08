# Gateway + WSL Auto-start

OpenClaw Gateway를 Windows + WSL2 환경에서 **재부팅/로그인 후 자동으로 시작**하도록 설정하는 가이드입니다.

## 환경

- Windows + WSL2 (Ubuntu 24.04)
- OpenClaw Gateway (포트 18789)
- systemd 사용자 서비스 + Windows 스타트업 폴더 활용

## 빠른 시작

1. WSL systemd 활성화 확인 (`/etc/wsl.conf`에 `systemd=true`)
2. systemd 사용자 서비스 생성 및 활성화
3. Windows 스타트업 스크립트 배치
4. 검증

각 단계는 아래 상세 가이드를 참고하세요.

---

## 1단계: 환경 확인

WSL에서 다음 명령 실행:

```bash
grep '^PRETTY_NAME=' /etc/os-release
cat /etc/wsl.conf
```

기대값:
- Ubuntu 배포가 올바름 (예: Ubuntu 24.04.x)
- `/etc/wsl.conf`에 다음이 포함됨:

```ini
[boot]
systemd=true
```

없으면 추가 후 WSL 재시작:

```powershell
wsl --shutdown
```

---

## 2단계: systemd 사용자 서비스 설치

`~/.config/systemd/user/openclaw-gateway.service` 생성:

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

활성화:

```bash
mkdir -p ~/.config/systemd/user
systemctl --user daemon-reload
systemctl --user enable --now openclaw-gateway.service
```

---

## 3단계: 포트 충돌 방지

로그에 "port 18789 already in use"가 나오고 서비스가 계속 재시작되면:

```bash
pkill -f openclaw-gateway || true
systemctl --user restart openclaw-gateway.service
```

---

## 4단계: Windows 로그인 시 WSL 자동 시작

`C:\Users\User\start-wsl-openclaw.cmd` 생성 (이 레포의 `start-wsl-openclaw.cmd` 참고):

```bat
@echo off
wsl.exe -d Ubuntu-24.04 -u conanssam -- bash -lc "systemctl --user start openclaw-gateway.service; exec bash"
```

이 파일(또는 바로가기)를 **스타트업 폴더**에 배치:

```
shell:startup
```

이렇게 하면 로그인 시 WSL이 자동으로 시작되어 사용자 systemd 서비스가 실행됩니다.

---

## 5단계: 검증

WSL 내부에서:

```bash
systemctl --user is-enabled openclaw-gateway.service
systemctl --user is-active openclaw-gateway.service
ss -ltnp | grep 18789
openclaw gateway status
```

건강 상태:
- enabled + active
- 127.0.0.1:18789 리스닝 중
- `openclaw gateway status`에서 런타임 실행 중, RPC 프로브 OK

---

## 문제 해결 맵

| 증상 | 원인 | 해결 |
|---|---|---|
| 로그인 후 대시보드 접속 안됨 | WSL이 아직 시작되지 않음 | 스타트업 스크립트 트리거 확인 |
| 서비스 비활성인데 포트 18789 리스닝 중 | 수동 프로세스가 포트 점유 | `pkill -f openclaw-gateway` 후 서비스 재시작 |
| `openclaw gateway install` 실패 | systemctl 체크 실패 | 사용자 유닛을 수동으로 작성 후 `systemctl --user daemon-reload && systemctl --user enable` |

---

## 파일 구조

```
gateway-wsl-autostart/
├── SKILL.md                      # OpenClaw 스킬 메타데이터
├── README.md                     # 이 파일
└── start-wsl-openclaw.cmd       # Windows 스타트업 스크립트
```

## 라이선스

MIT

---

**참고**: 이 가이드는 OpenClaw Gateway + WSL2 환경에서 systemd 사용자 서비스를 통해 자동 시작을 설정하는 방법을 설명합니다. 포트 번호(18789)와 사용자명(conanssam)은 환경에 맞게 수정하세요.
