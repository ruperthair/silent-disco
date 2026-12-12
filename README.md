# Silent Disco - BYOH (Bring Your Own Headphones)

A lightweight audio streaming setup for festivals where guests connect their own
phones and headphones to a live DJ feed over existing venue Wi-Fi.

## Concept

- DJ mixer line-out → server (Pi or MacBook) → Icecast HTTP stream
- Guests scan a QR code on their phone, a web page opens with a "tap to listen" button
- Audio plays through whatever headphones they have (wired or Bluetooth from phone)
- No app install required — works in any mobile browser (Safari, Chrome, Firefox)
- Scales to dozens/hundreds of listeners with minimal resources

## Hardware options

### Option A: Raspberry Pi (headless, portable)

- Raspberry Pi 3B+/4/5 (built-in Ethernet + Wi-Fi for connecting to venue network)
- USB sound card with stereo line-in (~£5-10, any class-compliant card works)
- Small screen or e-ink display for showing QR code (or just print it)
- Powered from USB power bank for portability

### Option B: M2 MacBook (simpler, already have it)

- Built-in 3.5mm jack is line-in capable (System Preferences → Sound → Input)
  - Note: on newer MacBooks this is combo jack, works as line-in when selected
- Or use a USB-C audio interface if needed
- Run the streaming stack natively or via Docker
- Display QR code fullscreen on the laptop screen

## Software stack

```
┌─────────────┐     ┌──────────┐     ┌──────────┐     ┌─────────────┐
│ DJ Mixer    │────▶│ Sound In │────▶│ DarkIce/ │────▶│  Icecast2   │
│ (line out)  │     │ ALSA/    │     │ ffmpeg   │     │  (HTTP      │
│             │     │ CoreAudio|     │ (encoder)│     │   stream)   │
└─────────────┘     └──────────┘     └──────────┘     └─────────────┘
                                                             │
                                                             ▼
                                                    ┌──────────────┐
                                                    │ Web page     │
                                                    │ (QR + player │
                                                    │ served by    │
                                                    │ Icecast or   │
                                                    │ simple HTTP) │
                                                    └──────────────┘
                                                             │
                                                             ▼
                                                    ┌──────────────┐
                                                    │ Phones on    │
                                                    │ venue Wi-Fi  │
                                                    │ (browser)    │
                                                    └──────────────┘
```

## Browser compatibility

HTML5 `<audio>` with an Icecast MP3 or Opus stream works on:

| Platform | Browser | Works? | Notes |
|----------|---------|--------|-------|
| iOS      | Safari  | Yes    | Requires user tap to start playback |
| iOS      | Chrome  | Yes    | Uses Safari's WebKit engine underneath |
| Android  | Chrome  | Yes    | Autoplay blocked, needs tap |
| Android  | Firefox | Yes    | Same tap requirement |

No native app needed. A single HTML page with a `<audio>` tag and a play button
is sufficient.

### iOS lock screen behaviour

Once playback starts, iOS keeps the audio session alive in the background and
shows media controls on the lock screen. The stream continues even if the user
switches apps. This is handled by the browser natively for `<audio>` elements —
no special code required.

## Encoding format

**Recommended: MP3 128kbps CBR**

- Universal compatibility (every browser, every device)
- Low CPU on server side
- Latency: ~2-5 seconds buffer (acceptable for silent disco — no reference signal)

Opus would be lower latency but has edge-case issues with older iOS Safari
versions. MP3 is the safe choice.

## Latency

Expect 2-8 seconds of delay between the mixer and listeners' ears. This is fine
because:
- There are no speakers in the room playing a "correct" version
- All listeners are in the same delay bubble
- The DJ monitors on wired headphones as normal

## Project structure

```
silent-disco/
├── README.md              ← this file
├── docs/
│   ├── pi-setup.md        ← Raspberry Pi setup instructions
│   └── mac-setup.md       ← MacBook setup instructions
├── web/
│   ├── index.html         ← landing page with QR code and audio player
│   └── vendor/            ← bundled QR code library
├── config/
│   ├── icecast.xml        ← Icecast2 config template
│   ├── darkice.cfg        ← DarkIce config template (Pi/Linux)
│   └── secrets.env        ← generated passwords (git-ignored)
├── run/                   ← filled-in configs and logs (git-ignored)
└── scripts/
    ├── start-stream.sh    ← one-command launcher (Pi)
    ├── start-stream-mac.sh ← one-command launcher (Mac)
    ├── passwords.sh       ← show or rotate the passwords
    └── lib/common.sh      ← shared helpers
```

## Quick start (Mac)

```bash
# Install dependencies
brew install icecast darkice  # or use ffmpeg instead of darkice

# Start Icecast, the encoder and the web player
# (pick the input with AUDIO_INPUT_DEVICE=:N, see docs/mac-setup.md)
./scripts/start-stream-mac.sh
```

## Quick start (Pi)

```bash
# Install dependencies
sudo apt install icecast2 darkice

# Set the sound card in config/darkice.cfg, then start everything

./scripts/start-stream.sh
```

## Passwords

Nothing is shipped with a default password. The first run of a start script
generates random Icecast passwords into `config/secrets.env` (mode 600,
git-ignored) and prints where to find them. The files in `config/` are
templates; the filled-in configs are written to `run/`, also git-ignored.

```bash
./scripts/passwords.sh show     # print them
./scripts/passwords.sh rotate   # make new ones, then restart the stream
```

## Offline by design

Everything the guests' phones load comes from the server: the player page, the
QR code library (bundled in `web/vendor/`) and the stream. Nothing needs the
internet, so it keeps working on a network with no uplink.

## TODO

- [x] Pi and Mac setup guides
- [x] Web player with QR code
- [x] Icecast and DarkIce configs, generated passwords
- [ ] Test on real hardware: Pi with a USB sound card, Mac line-in
- [ ] Test on real phones: iOS Safari (including lock screen), Android Chrome

## Licence

MIT, see [LICENSE](LICENSE). The bundled QR code library,
[qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator) by
Kazuhiko Arase, is also MIT licensed (notice at the top of the file).
