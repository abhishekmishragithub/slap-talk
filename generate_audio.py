#!/usr/bin/env python3
"""
Audio generator for SlapTalk v0.2 — uses Lightning v3.1 REST endpoint
which supports both stock voices AND cloned voices (peter-griffin, etc).

v3.1 doesn't accept emotion/prosody/accent params — text alone carries
the comedy. That's actually a feature: cloned celebrity voices stay
in-character better when we don't try to coax them sideways.
"""

import json
import os
import sys
import urllib.request
from pathlib import Path

from lines import PERSONALITIES, ALL_TIERS

ROOT = Path(__file__).resolve().parent
AUDIO_DIR = ROOT / "audio"
MANIFEST = ROOT / "manifest.json"
ENDPOINT = "https://api.smallest.ai/waves/v1/lightning-v3.1/get_speech"


def load_api_key() -> str:
    k = os.environ.get("SMALLEST_API_KEY")
    if k:
        return k
    for p in [ROOT / ".env.local", ROOT.parent / ".env.local",
              ROOT.parent / "lightning-v32-playground" / ".env.local"]:
        if p.exists():
            for line in p.read_text().splitlines():
                if line.startswith("SMALLEST_API_KEY="):
                    return line.split("=", 1)[1].strip().strip('"').strip("'")
    print("ERROR: SMALLEST_API_KEY not found", file=sys.stderr)
    sys.exit(1)


def synthesize(api_key: str, text: str, voice_id: str) -> bytes:
    payload = json.dumps({
        "text": text,
        "voice_id": voice_id,
        "sample_rate": 24000,
        "output_format": "wav",
        "add_wav_header": True,
        "speed": 1.0,
    }).encode()
    req = urllib.request.Request(
        ENDPOINT, data=payload,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        if resp.status != 200:
            raise RuntimeError(f"HTTP {resp.status}: {resp.read()[:200]}")
        return resp.read()


def main():
    api_key = load_api_key()
    AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    # Incremental by default — pass --force to re-synthesize everything
    # (e.g. after editing a line's text). Existing files are reused so
    # adding a new personality only costs API calls for that personality.
    force = "--force" in sys.argv
    if force:
        print("→ --force flag: wiping all audio")
        for f in AUDIO_DIR.glob("*.wav"):
            f.unlink()

    manifest = {"personalities": {}}
    total = sum(len(p[t]) for p in PERSONALITIES.values()
                for t in ALL_TIERS if t in p)
    done = 0

    for p_id, p in PERSONALITIES.items():
        manifest["personalities"][p_id] = {
            "label": p["label"],
            "subtitle": p.get("subtitle", ""),
            "voice_id": p["voice_id"],
            "model": p["model"],
        }
        for tier in ALL_TIERS:
            if tier not in p:
                continue
            tier_files = []
            for i, item in enumerate(p[tier]):
                # Lines now stored as (text,) tuples — emotion/prosody/accent
                # are no longer used since v3.1 doesn't accept them.
                text = item[0] if isinstance(item, tuple) else item
                file_name = f"{p_id}_{tier}_{i:02d}.wav"
                out_path = AUDIO_DIR / file_name
                if out_path.exists() and out_path.stat().st_size > 1000:
                    done += 1
                    tier_files.append({"file": file_name, "text": text})
                    continue
                try:
                    audio = synthesize(api_key, text, p["voice_id"])
                    out_path.write_bytes(audio)
                    done += 1
                    print(f"  [{done}/{total}] {file_name} ({len(audio)} bytes) — “{text[:55]}{'…' if len(text)>55 else ''}”")
                    tier_files.append({"file": file_name, "text": text})
                except Exception as e:
                    print(f"  FAILED {file_name}: {e}")
            manifest["personalities"][p_id][tier] = tier_files

    MANIFEST.write_text(json.dumps(manifest, indent=2))
    print(f"\nManifest: {MANIFEST}\nAudio:    {AUDIO_DIR}")


if __name__ == "__main__":
    main()
