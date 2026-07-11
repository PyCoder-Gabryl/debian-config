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
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v9 🚀${C_RESET}"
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
    echo " - sprawdzam: $cmd"
    command -v "$cmd" >/dev/null || MISSING_DEPS+=("$cmd")
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Brakuje: ${MISSING_DEPS[*]}${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
fi
echo -e "${C_GREEN}✔ Narzędzia OK${C_RESET}"

# --- KROK 2: ARCHITEKTURA ---
echo -e "${C_CYAN}[2/6] Architektura...${C_RESET}"
ARCH=$(uname -m)
echo "uname -m → $ARCH"

if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
else
    echo -e "${C_RED}Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE ---
echo -e "${C_CYAN}[3/6] Pobieranie informacji z GitHub...${C_RESET}"
RAW_JSON=$(curl -s "$API_URL")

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

# --- KROK 4: POBIERANIE I ROZPAKOWANIE ---
echo -e "${C_CYAN}[4/6] Pobieranie i rozpakowanie...${C_RESET}"

if [ -f "$LOCAL_FILE" ]; then
    echo "Plik istnieje."
    if ask "Pobrać ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
        echo "Pobieram..."
        curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    else
        echo -e "${C_BLUE}Używam istniejącego pliku.${C_RESET}"
    fi
else
    echo "Pobieram..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
fi

if [ -d "$EXTRACT_DIR" ]; then
    echo "Katalog rozpakowania istnieje."
    if ask "Rozpakować ponownie?" "N"; then
        rm -rf "$EXTRACT_DIR"
        mkdir -p "$EXTRACT_DIR"
        echo "Rozpakowuję..."
        tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
    else
        echo -e "${C_BLUE}Używam istniejącego katalogu.${C_RESET}"
    fi
else
    mkdir -p "$EXTRACT_DIR"
    echo "Rozpakowuję..."
    tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
fi

echo -e "${C_GREEN}✔ Rozpakowano${C_RESET}"

echo ""
echo "Zawartość katalogu rozpakowania:"
find "$EXTRACT_DIR" -maxdepth 3 -type d | sed 's/^/   /'

# --- KROK 5: WYKRYWANIE KATALOGU ---
echo ""
echo -e "${C_CYAN}[5/6] Wykrywanie katalogu GNAT Studio...${C_RESET}"

BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*-${ARCH_MATCH}-bin" | head -n 1)

echo "Znaleziony katalog:"
echo " → $BASE_DIR"

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}❌ NIE ZNALEZIONO katalogu GNAT Studio${C_RESET}"
    find "$EXTRACT_DIR" | sed 's/^/   /'
    exit 1
fi

echo -e "${C_GREEN}✔ Katalog GNAT Studio znaleziony${C_RESET}"

echo ""
echo -e "${C_YELLOW}SKRYPT CHCE SKOPIOWAĆ Z:${C_RESET}"
echo "   $BASE_DIR"
echo -e "${C_YELLOW}DO:${C_RESET}"
echo "   $INSTALL_DIR"
echo ""

if ask "Czy skopiować?" "Y"; then
    echo -e "${C_CYAN}Kopiuję...${C_RESET}"
    sudo rm -rf "$INSTALL_DIR"
    sudo mkdir -p "$INSTALL_DIR"
    sudo cp -av "$BASE_DIR/." "$INSTALL_DIR/"
    echo -e "${C_GREEN}✔ Skopiowano${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto kopiowanie.${C_RESET}"
fi

# --- KROK 6: TWORZENIE IKONY ---
echo ""
echo -e "${C_CYAN}[6/6] Tworzenie skrótu GNOME...${C_RESET}"

ICON_PATH="$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png"

echo "Ikona:"
echo " → $ICON_PATH"

if [ ! -f "$ICON_PATH" ]; then
    echo -e "${C_YELLOW}⚠ Ikona nie istnieje, używam domyślnej${C_RESET}"
    ICON_PATH="application-x-executable"
fi

EXEC_PATH="$INSTALL_DIR/bin/gnatstudio_exe"

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

if ask "Stworzyć ikonę programu?" "Y"; then
    sudo tee "$DESKTOP_FILE" >/dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne Ada
Exec=$EXEC_PATH
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
EOF

    echo -e "${C_GREEN}✔ Skrót utworzony${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto tworzenie skrótu.${C_RESET}"
fi

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona${C_RESET}"

if ask "Uruchomić GNAT Studio?" "Y"; then
    "$EXEC_PATH"
fi
