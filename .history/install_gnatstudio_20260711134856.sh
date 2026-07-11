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

# --- USTAWIENIA ---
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
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v3 🚀${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo ""

# --- FUNKCJA PYTAJĄCA ---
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
            * ) echo -e "${C_RED}Odpowiedz Y (Tak) lub N (Nie).${C_RESET}" ;;
        esac
    done
}

# --- KROK 1: SPRAWDŹ NARZĘDZIA ---
echo -e "${C_CYAN}[1/6] Sprawdzanie wymaganych narzędzi...${C_RESET}"
MISSING_DEPS=()
for cmd in curl tar grep find sudo; do
    if ! command -v "$cmd" &> /dev/null; then
        MISSING_DEPS+=("$cmd")
    fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Brakuje: ${MISSING_DEPS[*]}.${C_RESET}"
    echo -e "${C_CYAN}Instaluję brakujące pakiety przez apt...${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
else
    echo -e "${C_GREEN}✔ Wszystkie narzędzia dostępne.${C_RESET}"
fi

# --- KROK 2: ARCHITEKTURA ---
ARCH=$(uname -m)
echo -e "${C_CYAN}[2/6] Wykrywanie architektury...${C_RESET}"
if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    ARCH_MATCH="aarch64-linux"
else
    echo -e "${C_RED}Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE URL ---
echo -e "${C_CYAN}[3/6] Pobieram informacje z GitHub...${C_RESET}"
DOWNLOAD_URL=$(curl -s "$API_URL" | grep -i "browser_download_url" | grep "${ARCH_MATCH}" | grep -i "\.tar\.gz" | head -n 1 | cut -d '"' -f 4)

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Nie znaleziono paczki dla architektury ${ARCH_MATCH}.${C_RESET}"
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$DOWNLOADS_DIR/$FILE_NAME"
EXTRACT_DIR="$DOWNLOADS_DIR/${FILE_NAME%.tar.gz}_extracted"

echo -e "${C_GREEN}✔ Paczka: $FILE_NAME${C_RESET}"
echo -e "${C_CYAN}Pobieranie do: $LOCAL_FILE${C_RESET}"

# --- KROK 4: POBIERANIE I ROZPAKOWANIE ---
echo -e "${C_CYAN}[4/6] Sprawdzanie pobrania...${C_RESET}"

if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik już istnieje. Pobierać ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
    else
        echo -e "${C_BLUE}Używam istniejącego pliku.${C_RESET}"
    fi
fi

if [ ! -f "$LOCAL_FILE" ]; then
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone.${C_RESET}"
fi

if [ -d "$EXTRACT_DIR" ]; then
    if ask "Katalog rozpakowania istnieje. Nadpisać?" "N"; then
        rm -rf "$EXTRACT_DIR"
        mkdir -p "$EXTRACT_DIR"
    else
        echo -e "${C_BLUE}Używam istniejącego katalogu.${C_RESET}"
    fi
else
    mkdir -p "$EXTRACT_DIR"
fi

echo -e "${C_CYAN}Rozpakowywanie...${C_RESET}"
tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
echo -e "${C_GREEN}✔ Rozpakowano.${C_RESET}"

# --- KROK 5: INSTALACJA ---
echo -e "${C_CYAN}[5/6] Instalacja...${C_RESET}"

# Znajdujemy właściwy katalog GNAT Studio
BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 2 -type d -name "gnatstudio-*-${ARCH_MATCH}" | head -n 1)

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}Nie znaleziono katalogu GNAT Studio.${C_RESET}"
    exit 1
fi

echo -e "${C_GREEN}✔ Katalog programu: $BASE_DIR${C_RESET}"

if [ -d "$INSTALL_DIR" ]; then
    if ask "Instalacja istnieje. Nadpisać?" "Y"; then
        sudo rm -rf "$INSTALL_DIR"
    fi
fi

echo -e "${C_CYAN}Kopiuję do /opt/gnatstudio...${C_RESET}"
sudo mkdir -p "$INSTALL_DIR"
sudo cp -a "$BASE_DIR/." "$INSTALL_DIR/"
sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio

echo -e "${C_GREEN}✔ Instalacja zakończona.${C_RESET}"

# --- KROK 6: IKONA + SKRÓT ---
echo -e "${C_CYAN}[6/6] Tworzenie skrótu...${C_RESET}"

ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"

if [ ! -f "$ICON_PATH" ]; then
    echo -e "${C_YELLOW}⚠ Ikona nie znaleziona. Używam domyślnej.${C_RESET}"
    ICON_PATH="application-x-executable"
fi

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

sudo tee "$DESKTOP_FILE" > /dev/null <<EOF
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

if command -v update-desktop-database &> /dev/null; then
    sudo update-desktop-database /usr/share/applications/
fi

echo -e "${C_GREEN}✔ Skrót utworzony.${C_RESET}"

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona.${C_RESET}"
echo -e "${C_MAGENTA}Plik: ${C_GREEN}$LOCAL_FILE${C_RESET}"
echo -e "${C_MAGENTA}Rozpakowano: ${C_GREEN}$EXTRACT_DIR${C_RESET}"

if ask "Uruchomić GNAT Studio teraz?" "Y"; then
    "$INSTALL_DIR/bin/gnatstudio"
fi

echo -e "${C_GREEN}Gotowe.${C_RESET}"
