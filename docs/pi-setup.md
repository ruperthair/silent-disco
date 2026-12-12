# Raspberry Pi Setup Guide

Running the silent disco stream from a Raspberry Pi on existing venue Wi-Fi.

## Hardware

- Raspberry Pi 3B+ / 4 / 5
- USB sound card with stereo line-in (any class-compliant card, ~£5-10)
- microSD card with Raspberry Pi OS Lite
- USB power bank or mains power
- Optional: small screen for QR display, or just print it

## OS setup

Flash Raspberry Pi OS Lite (64-bit) to a microSD card using Raspberry Pi Imager.

In the imager's advanced settings:
- Enable SSH
- Set hostname: `silentdisco.local`
- Configure Wi-Fi with the venue network credentials

## Install dependencies

```bash
sudo apt update
sudo apt install -y icecast2 darkice ffmpeg qrencode
```

During icecast2 install it may ask to configure the system service. You can
say no: `start-stream.sh` runs its own Icecast with its own config.

## Passwords

The first run of a start script generates random passwords and saves them in
`config/secrets.env` (readable only by you, never committed). To see or change them:

```bash
./scripts/passwords.sh show
./scripts/passwords.sh rotate   # then restart the stream
```

## Verify USB sound card

```bash
# Plug in the USB sound card, then:
arecord -l
```

You should see something like:
```
card 1: Device [USB Audio Device], device 0: USB Audio [USB Audio]
  Subdevices: 1/1
  Subdevice #0: subdevice #0
```

Note the card number (1 in this example).

## Test recording

```bash
# Record 5 seconds to verify input works
arecord -D hw:1,0 -f S16_LE -r 44100 -c 2 -d 5 test.wav
aplay test.wav
```

## Configure DarkIce

Edit `config/darkice.cfg` — set the `device` to match your sound card:

```ini
device = hw:1,0
```

## Start the stream

```bash
./scripts/start-stream.sh
```

The files in `config/` are templates. The script fills in the passwords and
writes the real configs to `run/`, so to start things by hand run the script
once first and then use those:

```bash
icecast2 -c run/icecast.xml -b
darkice -c run/darkice.cfg
```

## Find your IP

```bash
hostname -I
```

## Display QR code in terminal

```bash
qrencode -t ANSIUTF8 "http://$(hostname -I | awk '{print $1}'):8000/live.mp3"
```

## Auto-start on boot (optional)

Create a systemd service:

```bash
sudo tee /etc/systemd/system/silent-disco.service << 'EOF'
[Unit]
Description=Silent Disco Stream
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStartPre=/bin/sleep 5
ExecStart=/home/pi/silent-disco/scripts/start-stream.sh
Restart=on-failure
User=pi

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl enable silent-disco
sudo systemctl start silent-disco
```

## Headless operation

If running without a display:
- Print the QR code in advance (once you know the IP)
- Or use a service like mDNS — guests go to `http://silentdisco.local:8000/`
  (works on iOS natively, Android needs mDNS support which most modern phones have)

## Power

- Pi 3B+: ~2.5W idle, ~5W streaming
- A 10,000mAh USB power bank gives ~8-10 hours of runtime
- Pi 4: slightly higher draw, ~6-8 hours on same bank

## Troubleshooting

### No audio from USB card
- Check `alsamixer` — select the USB card (F6) and verify capture levels
- Some cheap cards have separate "Line" and "Mic" inputs — ensure correct one

### Venue Wi-Fi won't give an IP
- Try Ethernet if available (Pi 3B+/4 have built-in Ethernet)
- Venue may need MAC address whitelisted — check with tech team

### Stream drops out
- Move Pi closer to venue AP
- Reduce bitrate in darkice.cfg: `bitrate = 96`
