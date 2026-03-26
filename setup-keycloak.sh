#!/bin/bash

DEFAULT_KC_VERSION="26.5.6"

# install jq if absent
if ! command -v jq &> /dev/null; then
	echo "'jq' is required. Installing jq..."

	sudo apt-get install -y jq &> /dev/null || sudo dnf install -y jq &> /dev/null || sudo yum install -y jq &> /dev/null || sudo pacman -Sy --noconfirm jq &> /dev/null || sudo apk add jq &> /dev/null

	if ! command -v jq &> /dev/null; then
		echo "ERROR: Couldn't install jq. Please install jq manually and retry."
		exit 1
	fi

	echo "Successfully installed jq!"
fi

# prompt user to set HOME variable if not already set
if [ -z "$HOME" ] || [ "$HOME" == "null" ]; then
	echo "ERROR: The attempt to set up Keycloak in the home directory will fail because HOME has not been set for some weird reason. Please set the value of the HOME variable and retry."
	exit 1
fi

echo "Fetching latest Keycloak version..."
KC_VERSION=$(curl -s "https://api.github.com/repos/keycloak/keycloak/releases/latest" | jq -r '.tag_name')

if [ -z "$KC_VERSION" ] || [ "$KC_VERSION" == "null" ]; then
	echo "WARNING: Failed to fetch latest Keycloak version. Defaulting to version 26.5.6."
	KC_VERSION="$DEFAULT_KC_VERSION"
else
	echo "Discovered latest Keycloak version: $KC_VERSION"
fi

URL="https://github.com/keycloak/keycloak/releases/download/$KC_VERSION/keycloak-$KC_VERSION.tar.gz"
TMP_FILE="/tmp/keycloak-$KC_VERSION.tar.gz"
INSTALL_DIR="$HOME/Keycloak"
KC_BIN_PATH="$INSTALL_DIR/keycloak-$KC_VERSION/bin"

mkdir -p "$INSTALL_DIR"

echo "Downloading Keycloak...."
curl -L -s -o "$TMP_FILE" "$URL"

if [ ! -s "$TMP_FILE" ]; then
	echo "ERROR: Download failed. The version or the extension did not match."
	exit 1
fi

echo "Extracting Keycloak to $INSTALL_DIR..."
if ! tar -xzf "$TMP_FILE" -C "$INSTALL_DIR"; then
	echo "ERROR: Extraction failed. The downloaded file might be corrupted."
	rm -f "$TMP_FILE"
	exit 1
fi

if [ ! -d "$INSTALL_DIR/keycloak-$KC_VERSION" ]; then
	echo "ERROR: Extraction succeeded but the expected 'keycloak-$KC_VERSION' directory is missing."
	rm -f "$TMP_FILE"
	exit 1
fi

echo "Extraction successful."
rm "$TMP_FILE"

# create symlink in /usr/local/bin
echo "Creating global command via symlink..."
chmod +x "$KC_BIN_PATH/kc.sh"

if sudo ln -sf "$KC_BIN_PATH/kc.sh" /usr/local/bin/kc.sh; then
	echo "Successfully linked 'kc.sh' to /usr/local/bin."
else
	echo "ERROR: Failed to create symlink. Please check your sudo permissions."
	exit 1
fi

