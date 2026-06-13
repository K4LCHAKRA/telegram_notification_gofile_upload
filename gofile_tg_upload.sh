#!/bin/bash
# Prompt user for required values
read -rp "Enter ZIP file name: " ZIP_FILE
read -rp "Enter JSON file name (optional, press Enter to skip): " JSON_FILE
read -rp "Enter Telegram Bot Token: " TG_TOKEN
read -rp "Enter Telegram Chat ID: " TG_CHAT_ID

# Validate ZIP file exists (required)
if [ ! -f "$ZIP_FILE" ]; then
    echo "ZIP file not found: $ZIP_FILE"
    exit 1
fi

# Validate JSON file exists only if provided (optional)
if [ -n "$JSON_FILE" ] && [ ! -f "$JSON_FILE" ]; then
    echo "JSON file not found: $JSON_FILE"
    exit 1
fi

# Download the GoFile upload script
wget -q https://raw.githubusercontent.com/kenway214/GoFile-Upload-Script/master/upload.sh
chmod +x upload.sh

upload_file() {
    local FILE="$1"
    local LABEL="$2"
    if [ -n "$FILE" ] && [ -f "$FILE" ]; then
        echo "Uploading $FILE..." >&2
        RESPONSE=$(bash upload.sh "$FILE" 2>&1)
        URL=$(echo "$RESPONSE" | grep -o 'https://gofile.io/d/[a-zA-Z0-9]*')
        echo "$LABEL URL: $URL" >&2
        echo "$URL"
    else
        echo "$LABEL not found, skipping." >&2
        echo ""
    fi
}

ZIP_URL=$(upload_file "$ZIP_FILE" "ZIP")
JSON_URL=$(upload_file "$JSON_FILE" "JSON")

INIT_BOOT_FILE=$(ls init_boot.img 2>/dev/null | head -n 1)
RECOVERY_FILE=$(ls recovery.img 2>/dev/null | head -n 1)
VENDOR_BOOT_FILE=$(ls vendor_boot.img 2>/dev/null | head -n 1)
BOOT_FILE=$(ls boot.img 2>/dev/null | head -n 1)

INIT_BOOT_URL=$(upload_file "$INIT_BOOT_FILE" "init_boot")
RECOVERY_URL=$(upload_file "$RECOVERY_FILE" "recovery")
VENDOR_BOOT_URL=$(upload_file "$VENDOR_BOOT_FILE" "vendor_boot")
BOOT_URL=$(upload_file "$BOOT_FILE" "boot")

# Build Telegram message
MESSAGE="✅ *Build Upload Complete!*
📦 *File:* \`${ZIP_FILE}\`
🔗 *Download:* ${ZIP_URL}"

[ -n "$JSON_URL" ] && MESSAGE="${MESSAGE}
📋 *JSON:* ${JSON_URL}"
[ -n "$BOOT_URL" ] && MESSAGE="${MESSAGE}
🥾 *Boot:* ${BOOT_URL}"
[ -n "$INIT_BOOT_URL" ] && MESSAGE="${MESSAGE}
🥾 *Init Boot:* ${INIT_BOOT_URL}"
[ -n "$VENDOR_BOOT_URL" ] && MESSAGE="${MESSAGE}
🥾 *Vendor Boot:* ${VENDOR_BOOT_URL}"
[ -n "$RECOVERY_URL" ] && MESSAGE="${MESSAGE}
🔧 *Recovery:* ${RECOVERY_URL}"

# Send to Telegram
curl -sS \
    -X POST \
    "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" \
    --data-urlencode "chat_id=${TG_CHAT_ID}" \
    --data-urlencode "parse_mode=Markdown" \
    --data-urlencode "text=${MESSAGE}"

echo "Telegram notified!"
