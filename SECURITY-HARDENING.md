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
| B-05 | Every program setup downloads is checked against a pinned SHA-256 in `scripts/config/SHA256SUMS`, covering 32 files: Node.js, llama.cpp, whisper.cpp, stable-diffusion.cpp, embedded Python and get-pip. A mismatch deletes the file and stops setup, and so does an unlisted file unless `UAIS_ALLOW_UNVERIFIED=1` is set. The in-app Windows backend download is checked too. The Microsoft VC++ installer (an always-latest link) must instead carry a valid Microsoft Authenticode signature. `get-pip.py` is pinned to an exact commit. | `scripts/config/SHA256SUMS`, `scripts/setup/verify-checksum.sh`, `scripts/setup/Verify-Checksum.ps1`, setup scripts, `serve.cjs` |
| B-06 | The third-party prebuilt Linux CUDA binary (`leaxer-ai` fork) is removed. CUDA builds from the official, pinned stable-diffusion.cpp source instead. | `scripts/setup/setup.sh` |
| B-07 | Model downloads must use `https://`. Image-model URLs must end in `.safetensors`, `.ckpt`, `.gguf` or `.zip`. | `scripts/server/serve.cjs` |
| B-08 | Launchers stop only this app's own engines (`llama-server`, `sd-*`) on ports 8080 and the text port. Other programs on those ports are left running with a warning. | `linux.sh`, `mac.sh`, `windows.bat`, `scripts/setup/stop-managed-backends.ps1` |
| B-09 | The text-to-speech runtime installs exact versions from a committed lockfile with `npm ci`, instead of floating `^` ranges with the lockfile deleted. The reset scripts no longer delete the frontend lockfile. | `scripts/config/tts-runtime/`, `scripts/setup/setup-tts.*`, `scripts/reset/reset.*` |
| B-10 | The llama.cpp auto-update asks `[y/N]` before downloading new binaries. It skips silently when not interactive. | `scripts/setup/update-llama.sh`, `scripts/setup/update-llama.ps1` |
| B-11 | Tar extraction refuses entries and links that would land outside the target folder. | `scripts/setup/extract_tar.py` |
| B-12 | The stray `__pycache__` bytecode is removed and ignored. | `.gitignore` |
| B-13 | **New finding, fixed:** the static file handler joined the raw request path onto the app folder, so a request containing `/../` could read any file the user can read. A browser can't send such a path, but a local program could, and so could anyone on the network if `UAIS_HOST` was set. Paths are now decoded once and must stay inside `app/dist`. | `scripts/server/serve.cjs` |
| CSP | The app page is served with a strict Content-Security-Policy: scripts, connections and workers only from the app itself, no plugins, no framing. | `scripts/server/serve.cjs` |

## Checksums: how they were obtained

The Node.js hashes match `nodejs.org/dist/v22.12.0/SHASUMS256.txt`. The other projects don't publish
checksum files, so those hashes were taken on 2026-12-01 by streaming each file from its official
HTTPS release URL. They guarantee you get exactly those bytes from then on. If you change a pinned
version, add the new file's hash to `SHA256SUMS`; a test fails if one is missing.

## Optional settings

- `UAIS_ALLOWED_HOSTS=myhost:1420,other:1420`: extra `host:port` names the server accepts.
  Only use this behind a reverse proxy **with a login** (for example Caddy `basic_auth` or Tailscale).
- `UAIS_HOST`: leave unset. Setting it exposes the server beyond your own computer.
- `UAIS_ALLOW_UNVERIFIED=1`: accept a download that has no pinned checksum. Use it only on purpose.
  A checksum mismatch is never accepted.
- Dev mode (`npm run dev`): the Vite proxy forwards with `changeOrigin`, so open the app through
  `serve.cjs` (port 1420) for normal use.

## Deliberately not done

- **B-04 per-launch token**: any program on the computer can load the page and read the token, and
  the same programs can already read the chat files directly, so it adds no real protection.
  B-02 and B-03 already block websites.
- **pip packages for the optional NPU modes** (OpenVINO, CoreML) are still unpinned. Pinning them
  needs testing on that hardware.

## Habits that still matter

Run the app only while using it, open it in a dedicated browser profile, download models only
from the catalog or trusted links, don't run it as Administrator/root, and encrypt the drive it's on.
