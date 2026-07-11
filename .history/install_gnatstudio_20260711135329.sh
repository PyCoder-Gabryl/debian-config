#!/bin/bash

clear
set -e

# --- KOLORY ---
C_RED='\e[1;31m'
C_GREEN='\e[1;32m'
C_YELLOW='\e[1;33m'
C_BLUE='\e[1;34m'
C_MAGENTA='\e[1;35m'
C_CYAN='\e[1;36m'
C_RESET='\e[0m'

API_URL="https://api.github.com/repos/AdaCore/gnatstudio/releases/latest"
INSTALL_DIR="/opt/gnatstudio"

# Preferowany katalog pobrań
if [ -d "$HOME/Pobrane" ]; then
    DOWNLOADS_DIR="$HOME/Pobrane"
elif [ -d "$HOME/Downloads" ]; then
    DOWNLOADS_DIR="$HOME/Downloads"
else
    DOWNLOADS_DIR="$HOME"
fi

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v4 (diagnostic) 🚀${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo ""

ask() {
    local prompt="$1"
    local default="$2"
    local reply

    if [ "$default" = "Y" ]; then
        prompt="${C_YELLOW}$prompt [Y/n] ${C_RESET}"
    else
        prompt="${C_YELLOW}$prompt [y/N] ${C_RESET}"
    fi

    while true; do
        echo -ne "$prompt"
        read -r reply
        if [ -z "$reply" ]; then
            reply=$default
        fi
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo -e "${C_RED}Odpowiedz Y lub N.${C_RESET}" ;;
        esac
    done
}

echo -e "${C_CYAN}[1/6] Sprawdzanie narzędzi...${C_RESET}"
for cmd in curl tar grep find sudo; do
    echo " - sprawdzam: $cmd"
    command -v "$cmd" >/dev/null || MISSING_DEPS+=("$cmd")
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Brakuje: ${MISSING_DEPS[*]}${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
fi
echo -e "${C_GREEN}✔ Narzędzia OK${C_RESET}"

echo -e "${C_CYAN}[2/6] Architektura...${C_RESET}"
ARCH=$(uname -m)
echo "uname -m → $ARCH"

if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    ARCH_MATCH="aarch64-linux"
else
    echo -e "${C_RED}Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

echo -e "${C_CYAN}[3/6] Pobieranie informacji z GitHub...${C_RESET}"
echo "Zapytanie: $API_URL"

RAW_JSON=$(curl -s "$API_URL")
echo "Odpowiedź JSON:"
echo "$RAW_JSON" | sed 's/^/   /'

DOWNLOAD_URL=$(echo "$RAW_JSON" | grep -i "browser_download_url" | grep "${ARCH_MATCH}" | grep -i "\.tar\.gz" | head -n 1 | cut -d '"' -f 4)

echo "Wykryty URL:"
echo " → $DOWNLOAD_URL"

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Nie znaleziono paczki dla architektury.${C_RESET}"
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$DOWNLOADS_DIR/$FILE_NAME"
EXTRACT_DIR="$DOWNLOADS_DIR/${FILE_NAME%.tar.gz}_extracted"

echo -e "${C_GREEN}✔ Paczka: $FILE_NAME${C_RESET}"
echo "Plik lokalny: $LOCAL_FILE"
echo "Katalog rozpakowania: $EXTRACT_DIR"

echo -e "${C_CYAN}[4/6] Pobieranie i rozpakowanie...${C_RESET}"

if [ -f "$LOCAL_FILE" ]; then
    echo "Plik istnieje."
    if ask "Pobrać ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
    fi
fi

if [ ! -f "$LOCAL_FILE" ]; then
    echo "Pobieram..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
fi

echo "Rozpakowuję..."
mkdir -p "$EXTRACT_DIR"
tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"

echo -e "${C_GREEN}✔ Rozpakowano${C_RESET}"

echo ""
echo "Zawartość katalogu rozpakowania:"
find "$EXTRACT_DIR" -maxdepth 3 -type d | sed 's/^/   /'

echo ""
echo "Szukam katalogu GNAT Studio wg wzorca:"
echo "gnatstudio-*-${ARCH_MATCH}"

BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*-${ARCH_MATCH}" | head -n 1)

echo "Znaleziony katalog:"
echo " → $BASE_DIR"

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}❌ NIE ZNALEZIONO katalogu GNAT Studio${C_RESET}"
    echo "Pokażę pełną strukturę katalogu:"
    find "$EXTRACT_DIR" | sed 's/^/   /'
    exit 1
fi

echo -e "${C_GREEN}✔ Katalog GNAT Studio znaleziony${C_RESET}"

echo -e "${C_CYAN}[5/6] Instalacja...${C_RESET}"

if [ -d "$INSTALL_DIR" ]; then
    if ask "Instalacja istnieje. Nadpisać?" "Y"; then
        sudo rm -rf "$INSTALL_DIR"
    fi
fi

sudo mkdir -p "$INSTALL_DIR"
sudo cp -a "$BASE_DIR/." "$INSTALL_DIR/"

echo -e "${C_GREEN}✔ Skopiowano do /opt/gnatstudio${C_RESET}"

echo ""
echo "Sprawdzam bin/gnatstudio:"
ls -l "$INSTALL_DIR/bin" | sed 's/^/   /'

echo -e "${C_CYAN}[6/6] Tworzenie skrótu...${C_RESET}"

ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"

echo "Ikona:"
echo " → $ICON_PATH"

if [ ! -f "$ICON_PATH" ]; then
    echo -e "${C_YELLOW}⚠ Ikona nie istnieje, używam domyślnej${C_RESET}"
    ICON_PATH="application-x-executable"
fi

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne Ada
Exec=$INSTALL_DIR/bin/gnatstudio
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
EOF

echo -e "${C_GREEN}✔ Skrót utworzony${C_RESET}"

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona${C_RESET}"

if ask "Uruchomić GNAT Studio?" "Y"; then
    "$INSTALL_DIR/bin/gnatstudio"
fi
