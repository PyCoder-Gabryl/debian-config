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
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v5 🚀${C_RESET}"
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
        if [ -z "$reply" ]; then reply=$default; fi
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo -e "${C_RED}Odpowiedz Y lub N.${C_RESET}" ;;
        esac
    done
}

# --- KROK 1: NARZĘDZIA ---
echo -e "${C_CYAN}[1/6] Sprawdzanie narzędzi...${C_RESET}"
for cmd in curl tar grep find sudo; do
    command -v "$cmd" >/dev/null || MISSING_DEPS+=("$cmd")
done
if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
fi
echo -e "${C_GREEN}✔ Narzędzia OK${C_RESET}"

# --- KROK 2: ARCHITEKTURA ---
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then ARCH_MATCH="x86_64-linux"; fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE ---
echo -e "${C_CYAN}[3/6] Pobieram informacje z GitHub...${C_RESET}"
DOWNLOAD_URL=$(curl -s "$API_URL" | grep "browser_download_url" | grep "$ARCH_MATCH" | grep ".tar.gz" | head -n 1 | cut -d '"' -f 4)

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$DOWNLOADS_DIR/$FILE_NAME"
EXTRACT_DIR="$DOWNLOADS_DIR/${FILE_NAME%.tar.gz}_extracted"

echo -e "${C_GREEN}✔ Paczka: $FILE_NAME${C_RESET}"

# --- KROK 4: POBIERANIE I ROZPAKOWANIE ---
echo -e "${C_CYAN}[4/6] Pobieranie i rozpakowanie...${C_RESET}"

if [ ! -f "$LOCAL_FILE" ]; then
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone${C_RESET}"
else
    echo -e "${C_BLUE}Plik już istnieje — nie pobieram ponownie.${C_RESET}"
fi

if [ ! -d "$EXTRACT_DIR" ]; then
    mkdir -p "$EXTRACT_DIR"
    echo -e "${C_CYAN}Rozpakowuję...${C_RESET}"
    tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
    echo -e "${C_GREEN}✔ Rozpakowano${C_RESET}"
else
    echo -e "${C_BLUE}Katalog rozpakowania istnieje — nie rozpakowuję ponownie.${C_RESET}"
fi

echo ""
echo -e "${C_CYAN}Zawartość rozpakowanego katalogu:${C_RESET}"
find "$EXTRACT_DIR" -maxdepth 2 -type d | sed 's/^/   /'

# --- KROK 5: WYKRYWANIE KATALOGU PROGRAMU ---
echo ""
echo -e "${C_CYAN}[5/6] Wykrywanie katalogu GNAT Studio...${C_RESET}"

BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 2 -type d -name "gnatstudio-*-${ARCH_MATCH}" | head -n 1)

echo "Znaleziony katalog:"
echo " → $BASE_DIR"

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}❌ NIE ZNALEZIONO katalogu GNAT Studio${C_RESET}"
    exit 1
fi

echo ""
echo -e "${C_YELLOW}SKRYPT CHCE SKOPIOWAĆ Z:${C_RESET}"
echo "   $BASE_DIR"

echo -e "${C_YELLOW}DO:${C_RESET}"
echo "   $INSTALL_DIR"

echo ""
ask "Czy na pewno skopiować?" "Y"

# --- KOPIOWANIE ---
echo -e "${C_CYAN}Kopiuję...${C_RESET}"

sudo rm -rf "$INSTALL_DIR"
sudo mkdir -p "$INSTALL_DIR"
sudo cp -a "$BASE_DIR/." "$INSTALL_DIR/"

echo -e "${C_GREEN}✔ Skopiowano${C_RESET}"

# --- WERYFIKACJA KOPII ---
echo ""
echo -e "${C_CYAN}Weryfikacja zawartości...${C_RESET}"

echo "Porównuję katalog źródłowy i docelowy..."

diff -qr "$BASE_DIR" "$INSTALL_DIR" || true

echo -e "${C_GREEN}✔ Weryfikacja zakończona${C_RESET}"

# --- IKONA ---
ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"

if [ ! -f "$ICON_PATH" ]; then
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
