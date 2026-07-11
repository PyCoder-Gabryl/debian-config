#!/bin/bash

clear

# Zatrzymanie skryptu w przypadku krytycznego błędu (ale nie w przypadku błędów samego GNAT Studio na końcu)
set -e

# --- 🎨 DEFINICJE KOLORÓW ---
C_RED='\e[1;31m'
C_GREEN='\e[1;32m'
C_YELLOW='\e[1;33m'
C_BLUE='\e[1;34m'
C_MAGENTA='\e[1;35m'
C_CYAN='\e[1;36m'
C_RESET='\e[0m'

# --- ⚙️ USTAWIENIA ---
API_URL="https://api.github.com/repos/AdaCore/gnatstudio/releases/latest"
INSTALL_DIR="/opt/gnatstudio"
TEMP_DIR="/tmp/gnatstudio_install"

echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio 🚀${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"
echo ""

# --- 🛠 FUNKCJA PYTAJĄCA ---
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
        echo -e -n "$prompt"
        read reply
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

# --- KROK 1: PAKIETY SYSTEMOWE ---
echo -e "${C_CYAN}[1/6] Sprawdzanie wymaganych pakietów systemowych...${C_RESET}"
MISSING_DEPS=()

for cmd in curl tar grep; do
    if ! command -v "$cmd" &> /dev/null; then
        MISSING_DEPS+=("$cmd")
    fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Brakuje następujących pakietów: ${MISSING_DEPS[*]}.${C_RESET}"
    echo -e "${C_CYAN}Instaluję brakujące pakiety przez apt (może wymagać hasła)...${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
    echo -e "${C_GREEN}Pakiety pomyślnie doinstalowane!${C_RESET}"
else
    echo -e "${C_GREEN}✔ Wszystkie wymagane narzędzia są na miejscu.${C_RESET}"
fi

# --- KROK 2: WYKRYWANIE ARCHITEKTURY ---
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
echo -e "${C_GREEN}✔ Rozpoznano architekturę: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE INFORMACJI Z GITHUB ---
echo -e "${C_CYAN}[3/6] Odpytywanie GitHub API o najnowszą wersję GNAT Studio...${C_RESET}"
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.tar\.gz" | head -n 1 | cut -d '"' -f 4)

if [ -z "$DOWNLOAD_URL" ]; then
    echo -e "${C_RED}Błąd: Nie udało się odnaleźć paczki tar.gz dla architektury $ARCH.${C_RESET}"
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$TEMP_DIR/$FILE_NAME"
echo -e "${C_GREEN}✔ Znaleziono nową paczkę: $FILE_NAME${C_RESET}"

mkdir -p "$TEMP_DIR"

# --- KROK 4: LOGIKA POBIERANIA ---
echo -e "${C_CYAN}[4/6] Sprawdzanie i pobieranie plików...${C_RESET}"
DO_DOWNLOAD=true
if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik $FILE_NAME już leży na dysku ($TEMP_DIR). Pobierać go z sieci jeszcze raz?" "N"; then
        rm -f "$LOCAL_FILE"
    else
        echo -e "${C_BLUE}Używamy pliku z pamięci podręcznej!${C_RESET}"
        DO_DOWNLOAD=false
    fi
fi

if $DO_DOWNLOAD; then
    echo -e "${C_CYAN}Rozpoczynam pobieranie (to duże archiwum, daj mu chwilę)...${C_RESET}"
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo -e "${C_GREEN}✔ Pobieranie zakończone!${C_RESET}"
fi

# --- KROK 5: LOGIKA INSTALACJI ---
echo -e "${C_CYAN}[5/6] Przygotowanie instalacji...${C_RESET}"
DO_INSTALL=true
if [ -d "$INSTALL_DIR" ]; then
    if ask "Wykryto ślad GNAT Studio w katalogu $INSTALL_DIR. Czy mam przeinstalować i nadpisać te pliki?" "Y"; then
        DO_INSTALL=true
    else
        echo -e "${C_BLUE}Zostawiamy w spokoju istniejącą instalację.${C_RESET}"
        DO_INSTALL=false
    fi
fi

if $DO_INSTALL; then
    echo -e "${C_CYAN}Czyszczenie folderu tymczasowego ekstrakcji...${C_RESET}"
    rm -rf "$TEMP_DIR/extracted"
    mkdir -p "$TEMP_DIR/extracted"
    
    echo -e "${C_CYAN}Rozpakowywanie archiwum (trwa mielenie plików tar.gz)...${C_RESET}"
    tar -xf "$LOCAL_FILE" -C "$TEMP_DIR/extracted"
    
    # Przeszukujemy rozpakowane pliki, by znaleźć wewnątrz katalog 'bin'
    BIN_DIR=$(find "$TEMP_DIR/extracted" -type d -name "bin" | head -n 1)
    
    if [ -n "$BIN_DIR" ]; then
        BASE_DIR=$(dirname "$BIN_DIR")
        echo -e "${C_CYAN}Instalacja głównych plików GNAT Studio w $INSTALL_DIR (wymaga sudo)...${C_RESET}"
        sudo rm -rf "$INSTALL_DIR"
        sudo cp -r "$BASE_DIR" "$INSTALL_DIR"
        
        # Opcjonalnie dowiązanie globalne dla komendy w terminalu
        sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio
        echo -e "${C_GREEN}✔ Instalacja zakończona sukcesem!${C_RESET}"
    else
        echo -e "${C_RED}Błąd: W archiwum nie odnaleziono katalogu binarnego. Coś jest nie tak z paczką z GitHub.${C_RESET}"
        exit 1
    fi
fi

# --- KROK 6: TWORZENIE SKRÓTU W SYSTEMIE I ODŚWIEŻANIE ---
echo -e "${C_CYAN}[6/6] Tworzenie eleganckiego skrótu systemowego i odświeżanie środowiska graficznego...${C_RESET}"
DESKTOP_DIR="$HOME/.local/share/applications"
mkdir -p "$DESKTOP_DIR"

ICON_PATH=$(find "$INSTALL_DIR/share" -type f \( -name "*gnatstudio*.png" -o -name "*gnatstudio*.svg" \) | head -n 1)

if [ -z "$ICON_PATH" ]; then
    echo -e "${C_YELLOW}Nie znalazłem dedykowanej ikony, system użyje domyślnej grafiki.${C_RESET}"
    ICON_PATH="gnatstudio"
fi

cat > "$DESKTOP_DIR/gnatstudio.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio
Comment=Zintegrowane środowisko programistyczne dla Ady
Exec=$INSTALL_DIR/bin/gnatstudio
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
EOF

# Wymuszenie odświeżenia bazy ikon w systemie, aby skrót pokazał się od razu w menu
if command -v update-desktop-database &> /dev/null; then
    update-desktop-database "$DESKTOP_DIR"
    echo -e "${C_GREEN}✔ Baza skrótów odświeżona! Powinieneś widzieć GNAT Studio w menu.${C_RESET}"
else
    echo -e "${C_YELLOW}⚠ Brak narzędzia 'update-desktop-database' w systemie. Ikona może pojawić się dopiero po ponownym zalogowaniu.${C_RESET}"
fi

# --- KROK 7: GŁOŚNE URUCHOMIENIE NA KONIEC ---
echo ""
echo -e "${C_MAGENTA}🎉 Proces instalacyjny dobiegł końca! 🎉${C_RESET}"
if ask "Czy chcesz uruchomić GNAT Studio w tym oknie terminala, aby zobaczyć ewentualne błędy?" "Y"; then
    echo -e "${C_CYAN}Uruchamiam bezpośrednio w terminalu. Jeśli programowi czegoś brakuje, błędy pojawią się poniżej:${C_RESET}"
    echo -e "${C_YELLOW}--------------------------------------------------${C_RESET}"
    
    # Wyłączamy strict mode (set +e), żeby skrypt nie wywalił się natychmiast przy błędzie uruchomienia
    set +e
    
    # Odpalamy bez ukrywania wyjścia. Błędy trafią prosto w terminal.
    "$INSTALL_DIR/bin/gnatstudio"
    
    echo -e "${C_YELLOW}--------------------------------------------------${C_RESET}"
    echo -e "${C_CYAN}Zakończono nasłuchiwanie programu.${C_RESET}"
fi

echo -e "${C_GREEN}Wszystko gotowe. Zobaczmy, z czym mamy do czynienia! 🚀${C_RESET}"