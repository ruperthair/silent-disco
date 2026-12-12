#!/bin/bash
# Start the silent disco stream on macOS
# Requires: brew install icecast ffmpeg

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/lib/common.sh"
load_secrets
ICECAST_CONF="$PROJECT_DIR/config/icecast.xml"
ICECAST_CONF_MAC="$RUN_DIR/icecast.xml"

echo "=== Silent Disco ==="
echo ""

# Get local IP
LOCAL_IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "localhost")
STREAM_URL="http://$LOCAL_IP:8000/live.mp3"
PLAYER_URL="http://$LOCAL_IP:8080/"

echo "Local IP: $LOCAL_IP"
echo "Player page: $PLAYER_URL"
echo "Stream URL: $STREAM_URL"
echo ""

# Fill in the Icecast config template with Homebrew paths and the passwords
render_template "$ICECAST_CONF" "$ICECAST_CONF_MAC" \
    "HOSTNAME=$LOCAL_IP" "ICECAST_SHARE=$(brew --prefix)/share/icecast" "LOGDIR=$RUN_DIR"

# Start Icecast
echo "Starting Icecast..."
icecast -c "$ICECAST_CONF_MAC" &
ICECAST_PID=$!
sleep 2

if ! kill -0 $ICECAST_PID 2>/dev/null; then
    echo "ERROR: Icecast failed to start. Check logs in $RUN_DIR/"
    exit 1
fi

echo "Icecast running (PID $ICECAST_PID)"
echo ""

# List audio devices
echo "Available audio input devices:"
ffmpeg -f avfoundation -list_devices true -i "" 2>&1 | grep -A 20 "audio devices" | grep "^\[" || true
echo ""

# Pick line-in / an external interface over the built-in mic; override with
# AUDIO_INPUT_DEVICE=:N
DETECTED_DEVICE=$(ffmpeg -f avfoundation -list_devices true -i "" 2>&1 | pick_audio_device)
AUDIO_DEVICE="${AUDIO_INPUT_DEVICE:-${DETECTED_DEVICE:-:0}}"
echo "Using audio input device: $AUDIO_DEVICE"
echo "(Set AUDIO_INPUT_DEVICE=:N to change, where N is the device index)"
echo ""

# Print QR code to terminal
echo "=== STREAM QR CODE ==="
if command -v qrencode &> /dev/null; then
    qrencode -t ANSIUTF8 "$PLAYER_URL"
elif command -v python3 &> /dev/null; then
    python3 -c "
import urllib.request, sys
try:
    # Try using qrcode library if installed
    import qrcode
    qr = qrcode.QRCode(box_size=1, border=1)
    qr.add_data('$PLAYER_URL')
    qr.print_ascii(invert=True)
except ImportError:
    print('Install qrencode (brew install qrencode) for terminal QR code')
    print('Player page: $PLAYER_URL')
"
fi
echo ""
echo "Share this URL with listeners: $PLAYER_URL"
echo ""

# Serve the web player too
echo "Starting web player on http://$LOCAL_IP:8080/"
write_web_config "$LOCAL_IP"
python3 -m http.server 8080 --directory "$PROJECT_DIR/web" &
WEB_PID=$!
echo ""
echo "Web player: http://$LOCAL_IP:8080/"
print_admin_details "$LOCAL_IP"
echo ""

# Cleanup on exit
cleanup() {
    echo ""
    echo "Shutting down..."
    kill $ICECAST_PID 2>/dev/null || true
    kill $WEB_PID 2>/dev/null || true
    kill $FFMPEG_PID 2>/dev/null || true
    rm -f "$ICECAST_CONF_MAC"
    echo "Done."
}
trap cleanup EXIT INT TERM

# Start ffmpeg encoder
echo "Starting audio stream (Ctrl+C to stop)..."
echo ""
ffmpeg -f avfoundation -i "$AUDIO_DEVICE" \
    -acodec libmp3lame -ab 128k -ac 2 -ar 44100 \
    -content_type audio/mpeg \
    -f mp3 "icecast://source:$SOURCE_PASSWORD@localhost:8000/live.mp3" &
FFMPEG_PID=$!

wait $FFMPEG_PID
