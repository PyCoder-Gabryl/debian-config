#!/bin/bash

# Zatrzymanie skryptu w przypadku krytycznego błędu
set -e

# --- 🎨 KOLORY ---
C_RED='\e[1;31m'; C_GREEN='\e[1;32m'; C_YELLOW='\e[1;33m'
C_BLUE='\e[1;34m'; C_MAGENTA='\e[1;35m'; C_CYAN='\e[1;36m'; C_RESET='\e[0m'

# --- ⚙️ USTAWIENIA ---
API_URL="https://api.github.com/repos/AdaCore/gnatstudio/releases/latest"
INSTALL_DIR="/opt/gnatstudio"
TEMP_DIR="/tmp/gnatstudio_install"

echo -e "${C_MAGENTA}🚀 Głośny Instalator GNAT Studio v5 🚀${C_RESET}"

# --- 🛠 FUNKCJA PYTAJĄCA ---
ask() {
    local prompt="$1"
    local default="$2"
    local reply
    [ "$default" = "Y" ] && prompt="${C_YELLOW}$prompt [Y/n] ${C_RESET}" || prompt="${C_YELLOW}$prompt [y/N] ${C_RESET}"
    while true; do
        echo -e -n "$prompt"; read reply; [ -z "$reply" ] && reply=$default
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo -e "${C_RED}Odpowiedz Y (Tak) lub N (Nie).${C_RESET}" ;;
        esac
    done
}

# --- KROK 1-3: POBIERANIE (BEZ ZMIAN) ---
# (Pakiety, Architektura, API - wszystko zostaje)
MISSING_DEPS=(); for cmd in curl tar grep find; do command -v "$cmd" &> /dev/null || MISSING_DEPS+=("$cmd"); done
if [ ${#MISSING_DEPS[@]} -ne 0 ]; then sudo apt-get install -y "${MISSING_DEPS[@]}"; fi

ARCH=$(uname -m); [ "$ARCH" = "x86_64" ] && ARCH_MATCH="x86_64-linux" || ARCH_MATCH="aarch64-linux"
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.tar\.gz" | head -n 1 | cut -d '"' -f 4)
FILE_NAME=$(basename "$DOWNLOAD_URL"); LOCAL_FILE="$TEMP_DIR/$FILE_NAME"; mkdir -p "$TEMP_DIR"

# --- KROK 4: POBIERANIE ---
if [ -f "$LOCAL_FILE" ] && ! ask "Plik już istnieje. Pobierać ponownie?" "N"; then echo "Używam lokalnego pliku."; else curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"; fi

# --- KROK 5: INSTALACJA Z WERYFIKACJĄ ---
echo -e "${C_CYAN}[5/8] Instalacja...${C_RESET}"
if ask "Zainstalować GNAT Studio w $INSTALL_DIR?" "Y"; then
    sudo rm -rf "$INSTALL_DIR"
    sudo mkdir -p "$INSTALL_DIR"
    rm -rf "$TEMP_DIR/extracted"; mkdir -p "$TEMP_DIR/extracted"
    
    echo "Rozpakowywanie..."
    tar -xf "$LOCAL_FILE" -C "$TEMP_DIR/extracted"
    
    # Próba inteligentnego znalezienia zawartości
    # Szukamy folderu, który zawiera bin, share lub podobne
    TARGET_CONTENT=$(find "$TEMP_DIR/extracted" -maxdepth 2 -type d \( -name "bin" -o -name "share" \) -printf '%h\n' | head -n 1)
    
    if [ -z "$TARGET_CONTENT" ]; then
        echo -e "${C_RED}BŁĄD: Nie znaleziono struktury plików w archiwum!${C_RESET}"
        ls -R "$TEMP_DIR/extracted" | head -n 20
        exit 1
    fi
    
    echo "Kopiowanie z $TARGET_CONTENT do $INSTALL_DIR..."
    sudo cp -a "$TARGET_CONTENT/." "$INSTALL_DIR/"
    
    # WERYFIKACJA
    if [ -f "$INSTALL_DIR/bin/gnatstudio" ]; then
        echo -e "${C_GREEN}✔ Instalacja poprawna: bin/gnatstudio istnieje.${C_RESET}"
    else
        echo -e "${C_RED}!!! BŁĄD KRYTYCZNY !!!${C_RESET}"
        echo "Plik bin/gnatstudio nie istnieje w $INSTALL_DIR."
        echo "Oto zawartość zainstalowanego folderu:"
        ls -R "$INSTALL_DIR" | head -n 20
        exit 1
    fi
    sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio
fi

# --- KROK 6: SKRÓT ---
echo -e "${C_CYAN}[6/8] Konfiguracja skrótu...${C_RESET}"
rm -f ~/.local/share/applications/gnat-studio-ide.desktop
cat <<EOF > ~/.local/share/applications/gnat-studio-ide.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio IDE
Exec=$INSTALL_DIR/bin/gnatstudio
Icon=$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF
update-desktop-database ~/.local/share/applications/
echo -e "${C_GREEN}✔ Skrót gotowy.${C_RESET}"

# --- KROK 7-8: CZYSZCZENIE I URUCHOMIENIE ---
if ask "Czyścić pliki tymczasowe?" "Y"; then rm -rf "$TEMP_DIR"; fi

if ask "Uruchomić GNAT Studio teraz?" "Y"; then
    "$INSTALL_DIR/bin/gnatstudio"
fi

echo -e "${C_GREEN}Gotowe!${C_RESET}"