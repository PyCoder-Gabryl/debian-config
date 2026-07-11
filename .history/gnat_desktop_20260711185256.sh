#!/bin/bash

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
echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v6 (Full) 🚀${C_RESET}"
echo -e "${C_MAGENTA}==========================================${C_RESET}"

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
echo -e "${C_CYAN}[1/8] Sprawdzanie wymaganych pakietów systemowych...${C_RESET}"
MISSING_DEPS=()
for cmd in curl tar grep find; do
    if ! command -v "$cmd" &> /dev/null; then MISSING_DEPS+=("$cmd"); fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo -e "${C_YELLOW}Instaluję: ${MISSING_DEPS[*]}...${C_RESET}"
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
else
    echo -e "${C_GREEN}✔ Pakiety są na miejscu.${C_RESET}"
fi

# --- KROK 2: ARCHITEKTURA ---
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then ARCH_MATCH="x86_64-linux"; else ARCH_MATCH="aarch64-linux"; fi
echo -e "${C_GREEN}✔ Architektura: $ARCH_MATCH${C_RESET}"

# --- KROK 3: POBIERANIE INFORMACJI ---
echo -e "${C_CYAN}[3/8] Sprawdzanie GitHub API...${C_RESET}"
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.tar\.gz" | head -n 1 | cut -d '"' -f 4)
FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$TEMP_DIR/$FILE_NAME"
mkdir -p "$TEMP_DIR"

# --- KROK 4: POBIERANIE ---
echo -e "${C_CYAN}[4/8] Logika pobierania...${C_RESET}"
if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik $FILE_NAME już jest w $TEMP_DIR. Pobierać ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
        curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    fi
else
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
fi

# --- KROK 5: INSTALACJA ---
echo -e "${C_CYAN}[5/8] Instalacja plików...${C_RESET}"
if ask "Czy zainstalować GNAT Studio w $INSTALL_DIR?" "Y"; then
    sudo rm -rf "$INSTALL_DIR"
    sudo mkdir -p "$INSTALL_DIR"
    rm -rf "$TEMP_DIR/extracted" && mkdir -p "$TEMP_DIR/extracted"
    
    tar -xf "$LOCAL_FILE" -C "$TEMP_DIR/extracted"
    
    # Inteligentne znalezienie katalogu z bin
    EXTRACTED_DIR=$(find "$TEMP_DIR/extracted" -type d -name "bin" | head -n 1 | xargs dirname)
    
    if [ -n "$EXTRACTED_DIR" ]; then
        sudo cp -a "$EXTRACTED_DIR/." "$INSTALL_DIR/"
        sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio
        echo -e "${C_GREEN}✔ Instalacja plików zakończona.${C_RESET}"
    else
        echo -e "${C_RED}❌ Błąd: Nie znaleziono katalogu bin w archiwum!${C_RESET}"
        exit 1
    fi
fi

# --- KROK 6: SKRÓT SYSTEMOWY ---
echo -e "${C_CYAN}[6/8] Konfiguracja skrótu...${C_RESET}"
if ask "Utworzyć skrót w menu programów?" "Y"; then
    EXEC_PATH="$INSTALL_DIR/bin/gnatstudio"
    ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"
    
    cat <<EOF > ~/.local/share/applications/gnat-studio-ide.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio IDE
Exec=$EXEC_PATH
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF
    update-desktop-database ~/.local/share/applications/
    echo -e "${C_GREEN}✔ Skrót utworzony.${C_RESET}"
fi

# --- KROK 7: CZYSZCZENIE POBRANYCH ---
echo -e "${C_CYAN}[7/8] Czyszczenie...${C_RESET}"
if ask "Czy wyczyścić pliki GNAT Studio z pobierania (/tmp/gnatstudio_install)?" "Y"; then
    rm -rf "$TEMP_DIR"
    echo -e "${C_GREEN}✔ Folder tymczasowy wyczyszczony.${C_RESET}"
else
    echo -e "${C_BLUE}Pliki pozostały w $TEMP_DIR.${C_RESET}"
fi

# --- KROK 8: URUCHOMIENIE ---
echo -e "${C_CYAN}[8/8] Uruchomienie...${C_RESET}"
if ask "Czy uruchomić GNAT Studio teraz?" "Y"; then
    if [ -f "$INSTALL_DIR/bin/gnatstudio" ]; then
        "$INSTALL_DIR/bin/gnatstudio"
    else
        echo -e "${C_RED}❌ Błąd: Plik uruchomieniowy nie istnieje!${C_RESET}"
    fi
fi

echo -e "${C_MAGENTA}🎉 Gotowe! 🎉${C_RESET}"