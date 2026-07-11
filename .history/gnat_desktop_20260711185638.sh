#!/bin/bash

# --- ⚙️ USTAWIENIA ---
INSTALL_DIR="/opt/gnatstudio"
TEMP_DIR="/tmp/gnatstudio_install"
API_URL="https://api.github.com/repos/AdaCore/gnatstudio/releases/latest"

echo -e "\e[1;35m🚀 Głośny Instalator GNAT Studio v7 (Precyzyjny) 🚀\e[0m"

# --- 🛠 FUNKCJA PYTAJĄCA ---
ask() {
    local prompt="$1"
    local default="$2"
    local reply
    [ "$default" = "Y" ] && prompt="\e[1;33m$prompt [Y/n] \e[0m" || prompt="\e[1;33m$prompt [y/N] \e[0m"
    while true; do
        echo -e -n "$prompt"; read reply; [ -z "$reply" ] && reply=$default
        case "$reply" in [Yy]* ) return 0 ;; [Nn]* ) return 1 ;; *) echo "Odpowiedz Y lub N." ;; esac
    done
}

# --- 1. POBIERANIE (BEZ ZMIAN) ---
mkdir -p "$TEMP_DIR"
ARCH=$(uname -m); [ "$ARCH" = "x86_64" ] && ARCH_MATCH="x86_64-linux" || ARCH_MATCH="aarch64-linux"
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.tar\.gz" | head -n 1 | cut -d '"' -f 4)
FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$TEMP_DIR/$FILE_NAME"

if [ -f "$LOCAL_FILE" ] && ! ask "Plik $FILE_NAME istnieje. Pobierać ponownie?" "N"; then 
    echo "Używam pliku z dysku."
else
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
fi

# --- 2. INSTALACJA Z PRECYZYJNYM WYSZUKIWANIEM ---
echo -e "\e[1;36m[2/3] Ekstrakcja i wykrywanie ścieżek...\e[0m"
rm -rf "$TEMP_DIR/extracted" && mkdir -p "$TEMP_DIR/extracted"
tar -xf "$LOCAL_FILE" -C "$TEMP_DIR/extracted"

# ZNAJDŹ PLIK WYKONYWALNY GNATSTUDIO
# Szukamy pliku, który nazywa się dokładnie 'gnatstudio' i jest wewnątrz folderu bin
FOUND_PATH=$(find "$TEMP_DIR/extracted" -type f -name "gnatstudio" | grep "/bin/gnatstudio" | head -n 1)

if [ -z "$FOUND_PATH" ]; then
    echo -e "\e[1;31m❌ BŁĄD: Nie znaleziono pliku 'bin/gnatstudio' w archiwum!\e[0m"
    echo "Oto co znajduje się w archiwum:"
    find "$TEMP_DIR/extracted" -maxdepth 3
    exit 1
fi

# Wyciągnij katalog nadrzędny (to co powinno być w /opt/gnatstudio)
# Jeśli bin/gnatstudio jest w .../xyz/bin/gnatstudio, to kopiujemy zawartość .../xyz/
INSTALL_ROOT=$(dirname "$(dirname "$FOUND_PATH")")

echo -e "\e[1;32m✔ Wykryto strukturę plików. Instaluję z: $INSTALL_ROOT\e[0m"

sudo rm -rf "$INSTALL_DIR"
sudo mkdir -p "$INSTALL_DIR"
sudo cp -a "$INSTALL_ROOT/." "$INSTALL_DIR/"

# --- 3. WERYFIKACJA I SKRÓT ---
if [ -f "$INSTALL_DIR/bin/gnatstudio" ]; then
    echo -e "\e[1;32m✔ Plik bin/gnatstudio istnieje na miejscu!\e[0m"
    sudo ln -sf "$INSTALL_DIR/bin/gnatstudio" /usr/local/bin/gnatstudio
    
    # Skrót
    echo -e "\e[1;36m[3/3] Tworzenie skrótu...\e[0m"
    ICON_PATH="$INSTALL_DIR/share/gnatstudio/icons/hicolor/32x32/apps/gnatstudio_logo.png"
    [ ! -f "$ICON_PATH" ] && ICON_PATH="" # Jeśli nie ma ikony, zostaw puste

    cat <<EOF > ~/.local/share/applications/gnat-studio-ide.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=GNAT Studio IDE
Exec=$INSTALL_DIR/bin/gnatstudio
Icon=$ICON_PATH
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF
    update-desktop-database ~/.local/share/applications/
    echo -e "\e[1;32m✔ Sukces. Skrót gotowy.\e[0m"
else
    echo -e "\e[1;31m❌ KRYTYCZNY BŁĄD: Kopiowanie zakończone, ale plik nadal nie istnieje w $INSTALL_DIR/bin/gnatstudio!\e[0m"
    ls -R "$INSTALL_DIR" | head -n 20
    exit 1
fi

if ask "Uruchomić GNAT Studio teraz?" "Y"; then
    "$INSTALL_DIR/bin/gnatstudio"
fi