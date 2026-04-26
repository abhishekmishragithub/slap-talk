# SlapTalk

**Your laptop has opinions.**

A macOS desktop companion that reacts to physical taps on your laptop with
expressive cloned-character voices. Slap it, ignore it, leave it open at
2am — it has something to say about all of it.

Built on Smallest AI's Lightning v3.1 cloned voices.
Light-theme neubrutalism + Her-style voice orb.

---

## What it does

Pick a character — 9 cloned voices ship in the box: **Peter Griffin**,
**Stewie Griffin**, **Drill Sergeant**, **Trump**, **Gordon Ramsay**,
**Morgan Freeman**, **Joe Rogan**, **David Attenborough**, **Walter White**.
The character lives in a glowing orb on your desktop and reacts to:

| Trigger | What happens |
| --- | --- |
| **Light tap** on the laptop | Soft put-down (`tier1`) |
| **Medium smack** | More frustrated (`tier2`) |
| **Hard slap** | Full angry response (`tier3`) |
| **3+ rapid taps within 1.5s** | Combo line + a fart sound effect underneath |
| **Blow on the mic** | Sustained low-amplitude air detected (`blow`) |
| **Whistle (1.5–3.5kHz)** | "Did you whistle at me?" (`whistle`) |
| **Copy/paste anything** | AI-trendy clipboard reaction (`clipboard`) |
| **Take a screenshot** | "Get my good side" (`screenshot`) |
| **No interaction for ~30s** | Unprompted idle taunt (max 2 per session) |
| **~14 slaps with mood at "enraged"** | Character quits, walks off |
| **Cmd+Tab away for 30s+** | "Where'd you go?" complaint |
| **Returning after being away** | Pretends not to care |
| **Lid close / system sleep** | Last-second "wait, don't!" |
| **Lid open / system wake** | Resentful welcome back |
| **Time of day** (morning / afternoon / late night) | Time-appropriate greeting |
| **Talk back after a slap** (opt-in) | STT → keyword classify → contextual reply |
| **No face in front of the camera** (opt-in) | Stays silent |

Mood escalates with continued slapping. After enough abuse the character
"breaks character" and quits — switching personality or the **reset mood**
button in Settings brings them back.

### Real-touch detection (v0.23+)

To filter out claps, voice, and ambient noise, every candidate slap runs
through an FFT bass-vs-mid energy ratio gate. Real impacts on aluminum
thump in 50–300 Hz; claps and voice spike in 800–2000 Hz. Tunable
threshold slider in Settings — different mics give different ratios.

On Intel Macs with the Sudden Motion Sensor (pre-2016), an additional
IOKit accelerometer cross-check confirms physical impact. Apple Silicon
Macs don't ship SMS hardware so this gate auto-disables; FFT alone does
the work.

---

## Quick start

### Run locally
```bash
cd slap-talk
bash build.sh         # produces SlapTalk.app
open SlapTalk.app     # launches the app
```

First launch will ask for **microphone permission** (System Settings →
Privacy & Security → Microphone). The mic is what detects taps; no audio
is ever recorded or transmitted anywhere.

### Adjust if light slaps don't trigger
Settings (gear icon) → drag the **Sensitivity** slider higher (1.5–2.0).
For loud rooms / aggressive slappers, drag it lower.

### Switch personality
Click any of the three personality cards at the top. Mood resets when
switching.

---

## What's in the box

```
slap-talk/
├── SlapTalk/                      # Swift sources
│   ├── SlapTalkApp.swift          # @main + window setup
│   ├── ContentView.swift          # main UI tree (neubrutalist layout)
│   ├── VoiceOrb.swift             # the breathing/pulsing orb
│   ├── PersonalityCard.swift      # chunky tab buttons
│   ├── MoodMeter.swift            # 6-block mood bar
│   ├── Caption.swift              # comic-panel speech bubble
│   ├── MicIndicator.swift         # mic status + level meter
│   ├── Theme.swift                # color palette + brutalist modifiers
│   ├── Coordinator.swift          # central state machine + observers
│   ├── SlapDetector.swift         # AVAudioEngine mic transient detector
│   ├── Player.swift               # voice + SFX playback
│   ├── Personality.swift          # manifest model + line lookup
│   └── Info.plist
├── lines.py                       # ALL line text + voice IDs (source of truth)
├── generate_audio.py              # synthesizes audio via Lightning v3.1
├── generate_sfx.py                # generates fart.wav (and other unused SFX)
├── manifest.json                  # generated — maps tiers → audio files
├── audio/
│   ├── *.wav                      # generated voice lines
│   └── sfx/fart.wav               # the only kept sound effect
├── Package.swift
├── build.sh                       # compiles + bundles SlapTalk.app
└── SlapTalk.app                   # the built artifact
```

---

## Adding new personalities or lines

### 1. Edit `lines.py`
Add or modify entries in `PERSONALITIES`. Each personality declares a
`voice_id` (Smallest stock or cloned voice), and lists of lines under
`tier1` / `tier2` / `tier3` / `combo` / `idle` / `quit` /
`time_morning` / `time_afternoon` / `time_lateNight` /
`app_leaving` / `app_returning` / `lid_closing` / `lid_opening`.

**TTS rules:**
- **Never write words in ALL CAPS** — Lightning will read the letters
  out loud (B-A-D). Use punctuation / repetition / ellipses for emphasis.
- Keep each line under ~140 characters (REST endpoint limit).
- Lightning v3.1 doesn't accept emotion/prosody params — voice + text alone
  carry the performance. Cloned celebrity voices are particularly strong.

### 2. Regenerate audio
```bash
python3 generate_audio.py
```
Wipes `audio/*.wav` and re-synthesizes everything. Reads
`SMALLEST_API_KEY` from environment or `.env.local`. Writes
`manifest.json` for the Swift app to consume.

### 3. Update the Swift personality list
In `Coordinator.swift`:
```swift
let availablePersonalities = ["peter", "stewie", "sergeant", "your_new_id"]
```

### 4. Rebuild
```bash
bash build.sh
open SlapTalk.app
```

---

## Architecture

```
┌──────────────────────────────────────────────────────────┐
│                       ContentView                          │
│  (background dot grid, header, picker, orb, mood, bubble) │
└────────────┬───────────────────────────────────┬─────────┘
             │ @EnvironmentObject                │
             ▼                                   ▼
        Coordinator                         VoiceOrb
        @ObservableObject                   (pure SwiftUI)
        ├ mood, slapCount, isQuit, isSpeaking
        ├ personalityID
        └ owns:
            SlapDetector  ──── AVAudioEngine tap on mic
            LinePlayer    ──── AVAudioPlayer (voice + SFX channels)
            ManifestStore ──── reads manifest.json + audio/*.wav from bundle
            NSWorkspace observers (sleep / wake / app focus)
            Time-of-day Timer (10-min interval, fires once per bucket)
```

**Slap detection logic** (`SlapDetector.swift`):
- 1024-sample buffer at the mic's native rate
- Computes per-buffer peak amplitude
- Maintains a slow EMA noise-floor (only updates when peak < 0.15)
- Fires on `peak > 0.18 / sensitivity` *and* `peak > floor × 6 / sensitivity`
- 800ms cooldown between fires
- Tier classification: peak > 0.62/s = hard, > 0.32/s = medium, else light

**Mood arc** (`Coordinator.swift`):
- 6 states: `chill` → `annoyed` → `frustrated` → `angry` → `enraged` → `quit`
- Hard slaps + multi-of-three slap counts bump the mood
- 12-second idle decays the mood by one notch
- 14 slaps in `enraged` state triggers the quit flow

**Combo + interrupt** (`Player.swift`):
- SFX uses its own `AVAudioPlayer` instance — always plays, never blocked
- Voice channel is exclusive *unless* `interruptCurrent` is set
- Combo lines (3+ rapid taps) interrupt mid-line and play with a fart layer

---

## Distribution — building a `.dmg`

```bash
bash export.sh
```

That's it. Produces `SlapTalk-<version>.dmg` (~89 MB) — bundles the app,
strips quarantine xattrs, ad-hoc signs, embeds a `/Applications` symlink
for drag-to-install.

Bump the version: edit `CFBundleShortVersionString` in
`SlapTalk/Info.plist` (e.g. `0.1` → `0.2`), then re-run `export.sh`.

### Sharing with friends (Gatekeeper bypass)

Since the DMG is **ad-hoc signed but not notarized** (notarization
requires a $99/yr Apple Developer account), recipients hit Gatekeeper on
first launch. Tell them:

1. Mount the DMG, drag SlapTalk to Applications
2. **First launch only:** right-click `SlapTalk` → **Open** → "Open"
   on the warning. After this once, normal double-click works forever.

After the first override macOS remembers, no more warnings.

### Sharing via GitHub Releases

```bash
# 1. Init the repo (one-time)
git init
git add .
git commit -m "v0.1 — initial release"

# 2. Create the GitHub repo + push
gh repo create slap-talk --public --source=. --remote=origin --push

# 3. Cut a release with the DMG attached
gh release create v0.1 SlapTalk-0.1.dmg \
  --title "SlapTalk v0.1" \
  --notes "First public release. 9 cloned voices, real-touch gate, talk-back, camera gate."
```

Friends now click your release link, download `SlapTalk-0.1.dmg`, and
drag-to-install.

For subsequent releases:
```bash
# bump version in Info.plist, then:
bash export.sh
git add . && git commit -m "v0.2 — what changed"
git tag v0.2 && git push --tags
gh release create v0.2 SlapTalk-0.2.dmg \
  --title "SlapTalk v0.2" --notes-from-tag
```

### What gets committed vs. ignored

`.gitignore` excludes:
- `.env.local` (your `SMALLEST_API_KEY`)
- `audio/*.wav` (115MB of synthesized voice files — regenerate via
  `python3 generate_audio.py`)
- `voice_samples/` (source clips for cloning — copyright-sensitive)
- `voice_clones.json` (your private voice IDs)
- `SlapTalk.app/`, `*.dmg`, `.build/` (build artifacts)
- `manifest.json` (regenerated)

Everything in the repo is the **source you need to rebuild**. Anyone
cloning your repo needs their own `SMALLEST_API_KEY` and would need to
re-clone the celebrity voices from their own audio samples — they
can't reuse your `voice_id`s because those are scoped to your account.

### Code signing & notarization (for clean public release)

To remove the Gatekeeper warning entirely:

1. **Apple Developer ID** required ($99/year)
2. Replace `codesign ... --sign -` with your Developer ID in `export.sh`:
   ```bash
   codesign --force --deep --options runtime \
     --sign "Developer ID Application: YOUR NAME (TEAMID)" \
     "${APP_BUNDLE}"
   ```
3. Add notarization step:
   ```bash
   xcrun notarytool submit SlapTalk-0.1.dmg \
     --apple-id "you@example.com" --team-id "YOURTEAMID" \
     --password "app-specific-password" --wait
   xcrun stapler staple SlapTalk-0.1.dmg
   ```

Then anyone can download → mount → drag, no warnings.

### Distribution channels
- **GitHub Releases** — free, version-tagged. Recommended for v0.x.
- **Gumroad** — charge $3–9, instant payout. Same path SlapMac took.
- **Direct download** — host the DMG on S3 / R2 / Vercel.
- **Mac App Store** — would require sandbox-compliant rewrite of the
  mic-tap detection. Not worth it for this app.

---

## Roadmap (queued)

- **v0.6 STT talk-back** — after every reaction, mic listens 4s; if you
  said something the character actually responds to it via Pulse STT +
  Claude + Lightning v3.1.
- **DeskRoast** — separate app that uses Continuity Camera + Vision to
  roast objects on your desk every 5 minutes.
- **CatPilot** — point your iPhone at your cat, voice their thoughts.
- **IPL Commentary Generator** — clone a famous commentator, generate
  cricket play-by-play.

---

## Credits + attribution

- TTS: [Smallest AI Lightning v3.1](https://smallest.ai/) cloned voices.
- Cloned voices used: `peter-griffin`, `stewie-griffin`, plus stock
  `robert` for the Drill Sergeant.
- Voice cloning legality: Family Guy character voices are used here for
  personal/educational use. Do not redistribute the audio files
  publicly without proper licensing.

---

## License

Personal-use prototype. Voice content and character likenesses belong to
their respective rights holders. Code may be reused freely; audio assets
may not.
