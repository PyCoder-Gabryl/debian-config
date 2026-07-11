#!/bin/bash

clear

# Zatrzymanie skryptu w przypadku jakiegokolwiek błędu
set -e

# --- USTAWIENIA ---
API_URL="https://api.github.com/repos/alire-project/alire/releases/latest"
INSTALL_DIR="/usr/local/bin"
TEMP_DIR="/tmp/alire_install"

# --- FUNKCJE POMOCNICZE ---

# Interaktywne pytania Tak/Nie
ask() {
    local prompt="$1"
    local default="$2"
    local reply

    if [ "$default" = "Y" ]; then
        prompt="$prompt [Y/n] "
    else
        prompt="$prompt [y/N] "
    fi

    while true; do
        read -p "$prompt" reply
        if [ -z "$reply" ]; then
            reply=$default
        fi
        case "$reply" in
            [Yy]* ) return 0 ;;
            [Nn]* ) return 1 ;;
            * ) echo "Odpowiedz Y (Tak) lub N (Nie)." ;;
        esac
    done
}

# --- KROK 1: AUTOMATYCZNE INSTALOWANIE ZALEŻNOŚCI ---
echo "Sprawdzanie wymaganych pakietów systemowych..."
MISSING_DEPS=()

for cmd in curl unzip grep; do
    if ! command -v "$cmd" &> /dev/null; then
        MISSING_DEPS+=("$cmd")
    fi
done

if [ ${#MISSING_DEPS[@]} -ne 0 ]; then
    echo "Wykryto brakujące pakiety: ${MISSING_DEPS[*]}"
    echo "Instalowanie zależności przez apt (wymaga uprawnień root)..."
    sudo apt-get update -qq
    sudo apt-get install -y "${MISSING_DEPS[@]}"
    echo "Zależności zostały pomyślnie zainstalowane."
else
    echo "Wszystkie wymagane narzędzia systemowe są już dostępne."
fi

# --- KROK 2: WYKRYWANIE ARCHITEKTURY PROCESORA ---
ARCH=$(uname -m)
echo "Wykryta architektura systemu: $ARCH"

if [ "$ARCH" = "x86_64" ]; then
    ARCH_MATCH="x86_64-linux"
elif [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    ARCH_MATCH="aarch64-linux"
else
    echo "Błąd: Nieobsługiwana architektura procesora: $ARCH"
    exit 1
fi

# --- KROK 3: SPRAWDZANIE REPOZYTORIUM GITHUB ---
echo "Pobieranie informacji o najnowszej wersji Alire..."
DOWNLOAD_URL=$(curl -s $API_URL | grep "browser_download_url.*${ARCH_MATCH}.*\.zip" | cut -d '"' -f 4)

if [ -z "$DOWNLOAD_URL" ]; then
    echo "Błąd: Nie udało się odnaleźć odpowiedniej paczki zip dla architektury $ARCH na GitHubie."
    exit 1
fi

FILE_NAME=$(basename "$DOWNLOAD_URL")
LOCAL_FILE="$TEMP_DIR/$FILE_NAME"
echo "Najnowsza dostępna paczka: $FILE_NAME"

mkdir -p "$TEMP_DIR"

# --- KROK 4: LOGIKA RE-POBIERANIA ---
DO_DOWNLOAD=true
if [ -f "$LOCAL_FILE" ]; then
    if ask "Plik $FILE_NAME był już wcześniej pobrany. Czy pobrać go ponownie?" "N"; then
        rm -f "$LOCAL_FILE"
    else
        echo "Używanie istniejącego pliku z pamięci podręcznej."
        DO_DOWNLOAD=false
    fi
fi

if $DO_DOWNLOAD; then
    echo "Pobieranie najnowszej wersji Alire..."
    curl -L -o "$LOCAL_FILE" "$DOWNLOAD_URL"
    echo "Pobieranie ukończone."
fi

# --- KROK 5: LOGIKA INSTALACJI / AKTUALIZACJI ---
DO_INSTALL=true
if command -v alr &> /dev/null; then
    CURRENT_VER=$(alr --version | head -n 1)
    if ask "Alire wykryte w systemie ($CURRENT_VER). Czy chcesz nadpisać obecną instalację?" "Y"; then
        DO_INSTALL=true
    else
        echo "Pominięto etap instalacji binarnej."
        DO_INSTALL=false
    fi
fi

if $DO_INSTALL; then
    echo "Rozpakowywanie archiwum..."
    # Czyszczenie poprzedniej zawartości katalogu ekstrakcji w tmp
    rm -rf "$TEMP_DIR/extracted"
    mkdir -p "$TEMP_DIR/extracted"
    unzip -q -o "$LOCAL_FILE" -d "$TEMP_DIR/extracted"
    
    # Odnalezienie pliku binarnego alr wewnątrz rozpakowanej struktury
    BIN_PATH=$(find "$TEMP_DIR/extracted" -type f -name "alr" | head -n 1)
    
    if [ -n "$BIN_PATH" ]; then
        echo "Kopiowanie pliku 'alr' globalnie do $INSTALL_DIR..."
        sudo cp "$BIN_PATH" "$INSTALL_DIR/alr"
        sudo chmod +x "$INSTALL_DIR/alr"
        echo "Instalacja powiodła się. Aktualna wersja systemowa: $(alr --version | head -n 1)"
    else
        echo "Błąd: Wewnątrz pobranego archiwum nie odnaleziono pliku wykonywalnego 'alr'."
        exit 1
    fi
fi

# --- KROK 6: LOGIKA INTERAKTYWNEJ KONFIGURACJI ---
if command -v alr &> /dev/null; then
    if ask "Czy chcesz teraz przeprowadzić konfigurację domyślnego toolchainu dla Ady?" "Y"; then
        echo "Uruchamianie konfiguracji środowiska Alire..."
        # Wywołanie bez su, ponieważ toolchain powinien być skonfigurowany w katalogu użytkownika (~/.config/alire)
        alr toolchain --select
        echo "Konfiguracja toolchainu została pomyślnie sfinalizowana."
    fi
fi

echo "Proces zakończony pomyślnie!"
