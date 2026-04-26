#!/usr/bin/env python3
"""
Bulk voice-clone uploader for SlapTalk.

Reads every WAV in voice_samples/, POSTs it to Smallest's voice-cloning
endpoint, and writes voice_clones.json with the resulting voice IDs so
generate_audio.py + lines.py can paste them in directly.

Endpoint:
  POST https://api.smallest.ai/waves/v1/voice-cloning
  multipart/form-data: displayName (str), file (audio), language (str)
  Returns: {"data": {"voiceId": "voice_..."}, ...}

Uses only stdlib — no `requests`, no `pip install`.
"""
import json
import mimetypes
import os
import sys
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SAMPLES_DIR = ROOT / "voice_samples"
OUT_FILE = ROOT / "voice_clones.json"
ENDPOINT = "https://api.smallest.ai/waves/v1/voice-cloning"


def load_api_key() -> str:
    k = os.environ.get("SMALLEST_API_KEY")
    if k:
        return k
    for p in [ROOT / ".env.local",
              ROOT.parent / ".env.local",
              ROOT.parent / "lightning-v32-playground" / ".env.local"]:
        if p.exists():
            for line in p.read_text().splitlines():
                if line.startswith("SMALLEST_API_KEY="):
                    return line.split("=", 1)[1].strip().strip('"').strip("'")
    sys.exit("ERROR: SMALLEST_API_KEY not found")


def encode_multipart(fields: dict, files: dict) -> tuple[bytes, str]:
    """Build a multipart/form-data body manually. fields: {name: str}.
    files: {name: (filename, bytes, mime)}."""
    boundary = "----SlapTalk" + uuid.uuid4().hex
    crlf = b"\r\n"
    parts: list[bytes] = []
    for name, val in fields.items():
        parts.append(f"--{boundary}".encode())
        parts.append(
            f'Content-Disposition: form-data; name="{name}"'.encode())
        parts.append(b"")
        parts.append(str(val).encode())
    for name, (filename, data, mime) in files.items():
        parts.append(f"--{boundary}".encode())
        parts.append(
            f'Content-Disposition: form-data; name="{name}"; '
            f'filename="{filename}"'.encode())
        parts.append(f"Content-Type: {mime}".encode())
        parts.append(b"")
        parts.append(data)
    parts.append(f"--{boundary}--".encode())
    parts.append(b"")
    body = crlf.join(parts)
    return body, f"multipart/form-data; boundary={boundary}"


def clone_one(api_key: str, sample: Path, display_name: str) -> dict:
    # IMPORTANT: macOS's mimetypes returns "audio/x-wav" for .wav files,
    # but the Smallest API only accepts the canonical types listed in the
    # docs (audio/wav, audio/wave, audio/mpeg, audio/webm, audio/mp4).
    # Force the canonical type by extension.
    ext = sample.suffix.lower()
    mime = {
        ".wav":  "audio/wav",
        ".mp3":  "audio/mpeg",
        ".webm": "audio/webm",
        ".mp4":  "audio/mp4",
        ".m4a":  "audio/mp4",
    }.get(ext, "audio/wav")
    body, ctype = encode_multipart(
        fields={"displayName": display_name, "language": "en"},
        files={"file": (sample.name, sample.read_bytes(), mime)},
    )
    req = urllib.request.Request(
        ENDPOINT, data=body,
        headers={"Authorization": f"Bearer {api_key}",
                 "Content-Type": ctype},
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            payload = json.loads(resp.read())
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        return {"error": f"HTTP {e.code}", "body": body}
    return payload


# Friendly names per file — what shows up in the smallest.ai dashboard.
DISPLAY_NAMES = {
    "trump.wav":         "trump-rally",
    "ramsay.wav":        "ramsay-yelling",
    "freeman.wav":       "morgan-freeman-narrator",
    "rogan.wav":         "joe-rogan-podcast",
    "attenborough.wav":  "david-attenborough-narrator",
    "walterwhite.wav":   "walter-white-knocks",
}


def main():
    api_key = load_api_key()
    if not SAMPLES_DIR.exists():
        sys.exit(f"ERROR: {SAMPLES_DIR} not found")

    samples = sorted(SAMPLES_DIR.glob("*.wav"))
    if not samples:
        sys.exit(f"ERROR: no .wav files in {SAMPLES_DIR}")

    # Resume support — skip files we already cloned successfully.
    existing: dict = {}
    if OUT_FILE.exists():
        existing = json.loads(OUT_FILE.read_text())

    print(f"→ uploading {len(samples)} samples to {ENDPOINT}")
    for sample in samples:
        key = sample.name
        if key in existing and existing[key].get("voiceId"):
            print(f"  ✓ {key} (cached: {existing[key]['voiceId']})")
            continue
        display = DISPLAY_NAMES.get(key, sample.stem)
        print(f"  → {key}  →  '{display}' …", flush=True)
        payload = clone_one(api_key, sample, display)
        if "error" in payload:
            print(f"    FAILED: {payload['error']}: {payload.get('body','')[:200]}")
            existing[key] = {"error": payload['error'],
                             "body": payload.get("body", "")[:500]}
            continue
        # API may return {"data": {"voiceId": ...}} or {"voiceId": ...}
        data = payload.get("data") or payload
        voice_id = data.get("voiceId") or data.get("voice_id") or data.get("id")
        if not voice_id:
            print(f"    FAILED: response missing voiceId: {json.dumps(payload)[:200]}")
            existing[key] = {"error": "no voiceId in response",
                             "raw": payload}
            continue
        print(f"    ✓ voice_id = {voice_id}")
        existing[key] = {"voiceId": voice_id, "displayName": display,
                         "raw": payload}
        # Save after each success so a partial failure isn't lost.
        OUT_FILE.write_text(json.dumps(existing, indent=2))

    OUT_FILE.write_text(json.dumps(existing, indent=2))
    print(f"\n→ wrote {OUT_FILE}")
    print("\n=== summary ===")
    for k, v in existing.items():
        if v.get("voiceId"):
            print(f"  {k:24s}  {v['voiceId']}")
        else:
            print(f"  {k:24s}  FAILED ({v.get('error','?')})")


if __name__ == "__main__":
    main()
