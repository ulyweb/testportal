# Security hardening (personal fork)

This copy is based on [techjarves/Portable-Local-Studio](https://github.com/techjarves/Portable-Local-Studio)
at commit `d081549`, audited and hardened for personal use. The audit found no malware.
The changes below fix the security bugs it found. App features are unchanged.

## What changed

| ID | Change | Files |
|----|--------|-------|
| B-01 | Zip extraction no longer goes through a shell, so a crafted download filename can't run commands. Download filenames are reduced to safe characters, and archives with `..` or absolute paths are refused. | `scripts/server/serve.cjs` |
| B-02 | The local server only answers its own page: it checks the Host header (blocks DNS rebinding), the Origin header and `Sec-Fetch-Site` (blocks other websites). All `Access-Control-Allow-Origin: *` headers are removed. It also adds `nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer` and `Cross-Origin-Resource-Policy: same-origin`. | `scripts/server/serve.cjs` |
| B-03 | POST bodies must be `application/json`, which closes the cross-site "text/plain form" trick. | `scripts/server/serve.cjs` |
| B-06 | The third-party prebuilt Linux CUDA binary (`leaxer-ai` fork) is removed. CUDA builds from the official, pinned stable-diffusion.cpp source instead. | `scripts/setup/setup.sh` |
| B-07 | Model downloads must use `https://`. Image-model URLs must end in `.safetensors`, `.ckpt`, `.gguf` or `.zip`. | `scripts/server/serve.cjs` |
| B-08 | Launchers stop only this app's own engines (`llama-server`, `sd-*`) on ports 8080 and the text port. Other programs on those ports are left running with a warning. | `linux.sh`, `mac.sh`, `windows.bat`, `scripts/setup/stop-managed-backends.ps1` |
| B-09 | The text-to-speech runtime installs exact versions from a committed lockfile with `npm ci`, instead of floating `^` ranges with the lockfile deleted. The reset scripts no longer delete the frontend lockfile. | `scripts/config/tts-runtime/`, `scripts/setup/setup-tts.*`, `scripts/reset/reset.*` |
| B-10 | The llama.cpp auto-update asks `[y/N]` before downloading new binaries. It skips silently when not interactive. | `scripts/setup/update-llama.sh`, `scripts/setup/update-llama.ps1` |
| B-11 | Tar extraction refuses entries and links that would land outside the target folder. | `scripts/setup/extract_tar.py` |
| B-12 | The stray `__pycache__` bytecode is removed and ignored. | `.gitignore` |

## Optional settings

- `UAIS_ALLOWED_HOSTS=myhost:1420,other:1420`: extra `host:port` names the server accepts.
  Only use this behind a reverse proxy **with a login** (for example Caddy `basic_auth` or Tailscale).
- `UAIS_HOST`: leave unset. Setting it exposes the server beyond your own computer.
- Dev mode (`npm run dev`): the Vite proxy forwards with `changeOrigin`, so open the app through
  `serve.cjs` (port 1420) for normal use.

## Not done yet (see the hardening plan)

- **B-05 checksums**: verify SHA-256 of every downloaded program (Node.js, llama.cpp, whisper.cpp,
  stable-diffusion.cpp, Python, get-pip, VC++ runtime). Hashes must be recorded from trusted downloads first.
- **B-04 per-launch token**: B-02 and B-03 already block websites. A token would also block other local programs.
- **Content-Security-Policy**: needs testing against KaTeX, the PDF.js worker and inline styles before it's turned on.

## Habits that still matter

Run the app only while using it, open it in a dedicated browser profile, download models only
from the catalog or trusted links, don't run it as Administrator/root, and encrypt the drive it's on.
