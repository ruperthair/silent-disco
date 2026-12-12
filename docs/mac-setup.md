# Mac Setup Guide

Running the silent disco stream from an M2 MacBook.

## Prerequisites

- macOS with Homebrew installed
- 3.5mm cable from DJ mixer line-out to MacBook audio input
  - The MacBook 3.5mm jack works as line-in (select in System Settings → Sound → Input)
  - Or use any USB-C audio interface with a line-in

## Install dependencies

```bash
brew install icecast ffmpeg
```

Note: DarkIce doesn't build well on macOS, so we use ffmpeg as the encoder.

## Configure line-in

1. Connect the DJ mixer to the Mac's audio input
2. System Settings → Sound → Input → select "External Microphone" (this is the line-in)
3. Set input level appropriately (you can monitor in Audio MIDI Setup.app)

## Find your audio input device

```bash
# List available audio devices
ffmpeg -f avfoundation -list_devices true -i ""
```

Look for your input device. It will show something like:
```
[AVFoundation input device @ ...] [0] MacBook Pro Microphone
[AVFoundation input device @ ...] [1] External Microphone
```

Note the audio device index (the number after the colon matters — audio devices
are prefixed with `:` in avfoundation).

## Passwords

The first run of `scripts/start-stream-mac.sh` generates random passwords and
saves them in `config/secrets.env` (readable only by you, never committed).
`./scripts/passwords.sh show` prints them; `./scripts/passwords.sh rotate`
makes new ones.

## Start Icecast

`config/icecast.xml` is a template. Run `./scripts/start-stream-mac.sh` once to
write the filled-in config to `run/icecast.xml`, then:

```bash
icecast -c run/icecast.xml
```

This runs in the foreground. Open another terminal for the encoder.

Default stream will be at: `http://<your-ip>:8000/live.mp3`

## Start encoding

```bash
# Replace ":1" with your audio input device index from the list above
ffmpeg -f avfoundation -i ":1" \
  -acodec libmp3lame -ab 128k -ac 2 -ar 44100 \
  -content_type audio/mpeg \
  -f mp3 "icecast://source:$(. config/secrets.env; echo $SOURCE_PASSWORD)@localhost:8000/live.mp3"
```

## Find your IP on the venue network

```bash
# Get your local IP
ipconfig getifaddr en0    # Wi-Fi
# or
ipconfig getifaddr en1    # Ethernet if connected via adapter
```

## Display QR code

Open `web/index.html` in a browser, or serve it:

```bash
cd web/
python3 -m http.server 8080
```

Then fullscreen the browser to show the QR code to guests.

The QR code points to the player page, `http://<your-ip>:8080/`. Opened
straight from disk (`file://`) it falls back to the raw stream URL.

## All-in-one script

```bash
./scripts/start-stream-mac.sh
```

This will:
1. Start Icecast in the background
2. Pick the audio input: line-in or an external interface if one is connected,
   otherwise the first device. Override with `AUDIO_INPUT_DEVICE=:N`
3. Start ffmpeg encoding
4. Print the stream URL and display a QR code in terminal

## Troubleshooting

### No audio input
- Check System Settings → Sound → Input is set to the correct device
- Check input volume isn't zero
- Try Audio MIDI Setup.app to verify signal

### Clients can't connect
- Ensure you're on the same network as the guests
- Check no firewall blocking port 8000
- macOS firewall: System Settings → Network → Firewall → allow icecast

### Stream buffering/dropping
- Reduce quality: change `-ab 128k` to `-ab 96k`
- Check Wi-Fi signal strength
- Too many listeners? Icecast handles hundreds, but venue Wi-Fi may not
