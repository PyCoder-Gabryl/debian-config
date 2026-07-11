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

# Preferowany katalog pobrań: Pobrane (Polish) lub Downloads
if [ -d "$HOME/Pobrane" ]; then
    DOWNLOADS_DIR="$HOME/Pobrane"
elif [ -d "$HOME/Downloads" ]; then
    DOWNLOADS_DIR="$HOME/Downloads"
else
    DOWNLOADS_DIR="$HOME"
fi

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v2 🚀${C_RESET}"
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
    echo -e "${C_CYAN}Instaluję brakujące pakiety przez apt (może wymagać hasła)...${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
    echo -e "${C_GREEN}Pakiety zainstalowane.${C_RESET}"
else
    echo -e "${C_GREEN}✔ Wszystkie narzędzia dostępne.${C_RESET}"
fi

# --- KROK 2: ARCHITEKTURA ---
ARCH=$(uname -m)
echo -e "${C_CYAN}[2/6] Wykrywanie architektury...${C_RESET}"
if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    ARCH_MATCH="aarch64-linux"
else
    echo -e "${C_RED}Błąd: Nieobsługiwana architektura: $ARCH${C_RESET}"
    exit 1
fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE URL Z GITHUB ---
echo -e "${C_CYAN}[3/6] Pobieram informacje z GitHub...${C_RESET}"
DOWNLOAD_URL=$(curl -s "$API_URL" | grep -i "browser_download_url" | grep "${ARCH_MATCH}" | grep -i "\.tar\.gz" | head -n 1 | cut -d '"' -f 4 || true)

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Błąd: Nie znaleziono paczki tar.gz dla architektury $ARCH_MATCH.${C_RESET}"
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$DOWNLOADS_DIR/$FILE_NAME"
EXTRACT_DIR="$DOWNLOADS_DIR/${FILE_NAME%.tar.gz}_extracted"

echo -e "${C_GREEN}✔ Paczka: $FILE_NAME${C_RESET}"
echo -e "${C_CYAN}Pobieranie do: $LOCAL_FILE${C_RESET}"

# --- KROK 4: POBIERANIE I ROZPAKOWANIE (nie usuwamy) ---
echo -e "${C_CYAN}[4/6] Sprawdzanie istniejącego pobrania i rozpakowania...${C_RESET}"
if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik $FILE_NAME już istnieje w $DOWNLOADS_DIR. Pobierać ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
    else
        echo -e "${C_BLUE}Używam istniejącego pliku: $LOCAL_FILE${C_RESET}"
    fi
fi

if [ ! -f "$LOCAL_FILE" ]; then
    echo -e "${C_CYAN}Pobieram plik...${C_RESET}"
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone: $LOCAL_FILE${C_RESET}"
fi

# Rozpakowujemy do EXTRACT_DIR i nie usuwamy go później
if [ -d "$EXTRACT_DIR" ]; then
    if ask "Katalog rozpakowania $EXTRACT_DIR już istnieje. Nadpisać jego zawartość?" "N"; then
        rm -rf "$EXTRACT_DIR"
        mkdir -p "$EXTRACT_DIR"
    else
        echo -e "${C_BLUE}Używam istniejącego katalogu rozpakowania: $EXTRACT_DIR${C_RESET}"
    fi
else
    mkdir -p "$EXTRACT_DIR"
fi

echo -e "${C_CYAN}Rozpakowywanie do $EXTRACT_DIR ...${C_RESET}"
tar -xf "$LOCAL_FILE" -C "$EXTRACT_DIR"
echo -e "${C_GREEN}✔ Rozpakowano do: $EXTRACT_DIR${C_RESET}"

# --- KROK 5: INSTALACJA Z ROZPAKOWANIA ---
echo -e "${C_CYAN}[5/6] Instalacja z rozpakowanego katalogu...${C_RESET}"
# Szukamy katalogu zawierającego bin/gnatstudio lub katalog bin
BIN_DIR=$(find "$EXTRACT_DIR" -type d -name "bin" | head -n 1 || true)

if [ -z "$BIN_DIR" ]; then
    echo -e "${C_RED}Błąd: Nie znaleziono katalogu bin w rozpakowanym archiwum.${C_RESET}"
    exit 1
fi

BASE_DIR=$(dirname "$BIN_DIR")
echo -e "${C_CYAN}Znaleziono bazowy katalog: $BASE_DIR${C_RESET}"

if [ -d "$INSTALL_DIR" ]; then
    if ask "Katalog instalacyjny $INSTALL_DIR istnieje. Nadpisać instalację?" "Y"; then
        sudo rm -rf "$INSTALL_DIR"
    else
        echo -e "${C_BLUE}Pominięto nadpisanie istniejącej instalacji.${C_RESET}"
    fi
fi

echo -e "${C_CYAN}Kopiuję pliki do $INSTALL_DIR (wymaga sudo)...${C_RESET}"
sudo mkdir -p "$INSTALL_DIR"
sudo cp -a "$BASE_DIR/." "$INSTALL_DIR/"
sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio 2>/dev/null || true
echo -e "${C_GREEN}✔ Instalacja zakończona.${C_RESET}"

# --- KROK 6: TWORZENIE SKRÓTU DLA GNOME (Debian) ---
echo -e "${C_CYAN}[6/6] Tworzenie skrótu w /usr/share/applications/...${C_RESET}"
# Szukamy ikony w zainstalowanym katalogu; ignorujemy wielkość liter i szukamy 'gnat' w nazwie pliku
ICON_PATH=$(find "$INSTALL_DIR" -type f -iregex '.*gnat.*\.\(png\|svg\|ico\|xpm\)' | head -n 1 || true)

if [ -z "$ICON_PATH" ]; then
    echo -e "${C_YELLOW}⚠ Nie znaleziono ikony zawierającej 'gnat'. Użyję domyślnej ikony systemowej.${C_RESET}"
    ICON_PATH=""
else
    echo -e "${C_GREEN}✔ Znaleziono ikonę: $ICON_PATH${C_RESET}"
fi

DESKTOP_FILE="/usr/share/applications/gnatstudio.desktop"
echo -e "${C_CYAN}Tworzę plik: $DESKTOP_FILE${C_RESET}"

# Tworzymy plik desktop z pełną ścieżką do Exec i Icon (jeśli jest)
if [ -n "$ICON_PATH" ]; then
    ICON_LINE="Icon=$ICON_PATH"
else
    ICON_LINE="Icon=application-x-executable"
fi

sudo tee "$DESKTOP_FILE" > /dev/null <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne dla Ady
Exec=$INSTALL_DIR/bin/gnatstudio
$ICON_LINE
Terminal=false
Categories=Development;IDE;
EOF

if command -v update-desktop-database &> /dev/null; then
    sudo update-desktop-database /usr/share/applications/ || true
    echo -e "${C_GREEN}✔ Skrót utworzony i baza skrótów odświeżona.${C_RESET}"
else
    echo -e "${C_YELLOW}⚠ update-desktop-database nie jest dostępne. Skrót pojawi się po przelogowaniu.${C_RESET}"
fi

echo ""
echo -e "${C_MAGENTA}🎉 Instalacja zakończona. Plik pobrany: ${C_GREEN}$LOCAL_FILE${C_MAGENTA}, rozpakowano do: ${C_GREEN}$EXTRACT_DIR${C_MAGENTA}.${C_RESET}"
if ask "Czy chcesz uruchomić GNAT Studio teraz w tym terminalu?" "Y"; then
    echo -e "${C_CYAN}Uruchamiam GNAT Studio. Wyjście programu pojawi się w tym terminalu.${C_RESET}"
    echo -e "${C_YELLOW}--------------------------------------------------${C_RESET}"
    set +e
    "$INSTALL_DIR/bin/gnatstudio"
    set -e
    echo -e "${C_YELLOW}--------------------------------------------------${C_RESET}"
    echo -e "${C_CYAN}Proces GNAT Studio zakończony.${C_RESET}"
else
    echo -e "${C_BLUE}Pominięto uruchomienie programu.${C_RESET}"
fi

echo -e "${C_GREEN}Gotowe. Możesz teraz znaleźć GNAT Studio w menu aplikacji GNOME.${C_RESET}"
