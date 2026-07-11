#!/bin/bash

clear

echo "Instalator: v10."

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
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v10 🚀${C_RESET}"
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
MISSING_DEPS=()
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
elif [[ "$ARCH" == "aarch64" || "$ARCH" == "arm64" ]]; then
    ARCH_MATCH="aarch64-linux"
else
    echo -e "${C_RED}Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE (znajdź URL) ---
echo -e "${C_CYAN}[3/6] Pobieranie informacji z GitHub...${C_RESET}"
RAW_JSON=$(curl -s "$API_URL")
DOWNLOAD_URL=$(echo "$RAW_JSON" | grep -i "browser_download_url" | grep "${ARCH_MATCH}" | grep -i "\.tar\.gz" | head -n 1 | cut -d '"' -f 4 || true)

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Nie znaleziono paczki dla architektury ${ARCH_MATCH}.${C_RESET}"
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
    echo "Plik istnieje: $LOCAL_FILE"
    if ask "Pobrać ponownie?" "N"; then
        echo "Usuwam stary plik i pobieram ponownie..."
        rm -f "$LOCAL_FILE"
        curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
        echo -e "${C_GREEN}✔ Pobieranie zakończone${C_RESET}"
    else
        echo -e "${C_BLUE}Używam istniejącego pliku.${C_RESET}"
    fi
else
    echo "Pobieram..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone${C_RESET}"
fi

if [ -d "$EXTRACT_DIR" ]; then
    echo "Katalog rozpakowania istnieje: $EXTRACT_DIR"
    if ask "Rozpakować ponownie?" "N"; then
        echo "Usuwam katalog rozpakowania i rozpakowuję ponownie..."
        rm -rf "$EXTRACT_DIR"
        mkdir -p "$EXTRACT_DIR"
        tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
        echo -e "${C_GREEN}✔ Rozpakowano ponownie${C_RESET}"
    else
        echo -e "${C_BLUE}Używam istniejącego katalogu rozpakowania.${C_RESET}"
    fi
else
    mkdir -p "$EXTRACT_DIR"
    echo "Rozpakowuję..."
    tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
    echo -e "${C_GREEN}✔ Rozpakowano${C_RESET}"
fi

echo ""
echo "Zawartość katalogu rozpakowania (maxdepth 3):"
find "$EXTRACT_DIR" -maxdepth 3 -type d | sed 's/^/   /'

# --- KROK 5: WYKRYWANIE KATALOGU GNAT STUDIO ---
echo ""
echo -e "${C_CYAN}[5/6] Wykrywanie katalogu GNAT Studio...${C_RESET}"

# dopasuj wzorzec kończący się na -bin (różne nazwy wersji)
BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*-${ARCH_MATCH}-bin" | head -n 1 || true)

# fallback: jeśli nie ma -bin, spróbuj bez -bin (dla innych paczek)
if [ -z "$BASE_DIR" ]; then
    BASE_DIR=$(find "$EXTRACT_DIR" -maxdepth 3 -type d -name "gnatstudio-*${ARCH_MATCH}*" | head -n 1 || true)
fi

echo "Znaleziony katalog:"
echo " → $BASE_DIR"

if [ -z "$BASE_DIR" ]; then
    echo -e "${C_RED}❌ NIE ZNALEZIONO katalogu GNAT Studio${C_RESET}"
    echo "Pełna struktura rozpakowania:"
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
    echo -e "${C_CYAN}Kopiuję (wypisuję pliki)...${C_RESET}"
    sudo rm -rf "$INSTALL_DIR"
    sudo mkdir -p "$INSTALL_DIR"
    # cp -av wypisze każdy plik; zapamiętamy liczbę plików przed i po
    sudo cp -av "$BASE_DIR/." "$INSTALL_DIR/"
    echo -e "${C_GREEN}✔ Skopiowano${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto kopiowanie.${C_RESET}"
fi

# --- KROK 6: TWORZENIE SKRÓTU / IKONY ---
echo ""
echo -e "${C_CYAN}[6/6] Tworzenie skrótu GNOME i ikony...${C_RESET}"

# preferowana ikona: splash (jeśli jest), potem logo, inaczej domyślna
SPLASH="$INSTALL_DIR/share/gnatstudio/gnatstudio-splash.png"
LOGO="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"

if [ -f "$SPLASH" ]; then
    ICON_PATH="$SPLASH"
elif [ -f "$LOGO" ]; then
    ICON_PATH="$LOGO"
else
    ICON_PATH="application-x-executable"
fi

echo "Wybrana ikona:"
echo " → $ICON_PATH"

EXEC_PATH="$INSTALL_DIR/bin/gnatstudio_exe"
if [ ! -x "$EXEC_PATH" ]; then
    # fallback: starsza nazwa
    if [ -x "$INSTALL_DIR/bin/gnatstudio" ]; then
        EXEC_PATH="$INSTALL_DIR/bin/gnatstudio"
    fi
fi

echo "Wykryty plik wykonywalny:"
echo " → $EXEC_PATH"

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"

if ask "Stworzyć ikonę programu (plik .desktop)?" "Y"; then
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
    if command -v update-desktop-database &> /dev/null; then
        sudo update-desktop-database /usr/share/applications/ || true
    fi
    echo -e "${C_GREEN}✔ Skrót utworzony: $DESKTOP_FILE${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto tworzenie skrótu.${C_RESET}"
fi

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona${C_RESET}"
echo ""

# --- URUCHOMIENIE ---
if ask "Uruchomić GNAT Studio teraz?" "Y"; then
    if [ -x "$EXEC_PATH" ]; then
        echo -e "${C_CYAN}Uruchamiam: $EXEC_PATH${C_RESET}"
        # uruchamiamy w tym terminalu, aby widzieć output
        "$EXEC_PATH"
    else
        echo -e "${C_RED}Nie znaleziono pliku wykonywalnego do uruchomienia: $EXEC_PATH${C_RESET}"
    fi
else
    echo -e "${C_BLUE}Pominięto uruchomienie.${C_RESET}"
fi

echo -e "${C_GREEN}Gotowe.${C_RESET}"
