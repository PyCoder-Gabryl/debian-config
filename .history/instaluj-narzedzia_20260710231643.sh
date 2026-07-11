#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-narzedzia.sh
# OPIS: Interaktywny i bezpieczny instalator nowoczesnego zestawu terminalowego.
# PRZEZNACZENIE: Debian 14 (Forky)
# FUNKCJE: Zapowiadanie, weryfikacja stanu, inteligentny upgrade i raportowanie błędów.
# ==============================================================================

set -u # Zabezpieczenie przed pustymi zmiennymi

# Kolory dla lepszej czytelności raportów
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # Reset kolorów

echo -e "${BLUE}======================================================================${NC}"
echo -e "${BLUE}       NOWOCZESNY INSTALATOR NARZĘDZI TERMINALOWYCH DLA DEBIANA       ${NC}"
echo -e "${BLUE}======================================================================${NC}"

# KROK 1: Sprawdzenie uprawnień roota
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}BŁĄD: Brak uprawnień administratora! Uruchom: sudo $0${NC}"
    exit 1
fi

# KROK 2: Odświeżenie repozytoriów
echo -e "\n${YELLOW}[KROK 1] Aktualizacja bazy danych pakietów APT...${NC}"
if apt update; then
    echo -e "${GREEN}[SUKCES] Lista pakietów została zaktualizowana.${NC}"
else
    echo -e "${RED}[BŁĄD] Nie udało się odświeżyć repozytoriów. Sprawdź internet.${NC}"
    exit 1
fi

# Lista wszystkich zdefiniowanych wcześniej narzędzi do zainstalowania
# Klucz: Nazwa pakietu APT | Wartość: Przyjazny opis dla użytkownika
declare -A PAKIETY=(
    ["build-essential"]="Narzędzia kompilacji (Kompilator GCC, Make itp.)"
    ["git"]="System kontroli wersji Git"
    ["curl"]="Narzędzie do pobierania plików URL (curl)"
    ["wget"]="Narzędzie do pobierania plików z sieci (wget)"
    ["htop"]="Klasyczny tekstowy monitor procesów"
    ["btop"]="Nowoczesny, graficzny monitor podzespołów i procesów"
    ["micro"]="Intuicyjny edytor tekstu obsługujący myszkę i skróty PC"
    ["ncdu"]="Tekstowy analizator zajętości dysku"
    ["tldr"]="Uproszczona baza pomocy i przykładów dla komend"
    ["dnsutils"]="Narzędzia diagnostyki sieciowej i DNS (dig, nslookup)"
    ["net-tools"]="Klasyczny zestaw sieciowy (przywraca komendę ifconfig)"
    ["iperf3"]="Narzędzie do testowania wydajności i przepustowości sieci"
    ["jq"]="Procesor i parser plików tekstowych JSON"
    ["lnav"]="Zaawansowana, kolorowana przeglądarka logów systemowych"
    ["ccze"]="Narzędzie do kolorowania danych wyjściowych i logów"
    ["fzf"]="Interaktywna wyszukiwarka historii i plików (Fuzzy Finder)"
    ["fd-find"]="Błyskawiczny, nowoczesny zamiennik komendy find"
    ["ripgrep"]="Ekstremalnie szybka wyszukiwarka fraz wewnątrz plików (rg)"
    ["eza"]="Nowoczesny i kolorowy zamiennik komendy ls"
    ["bat"]="Nowoczesny zamiennik cat z numerowaniem linii i składnią"
)

echo -e "\n${YELLOW}[KROK 2] Rozpoczynam procedurę instalacji i weryfikacji...${NC}"

# Iteracja po każdym pakiecie z osobna
for pakiet in "${!PAKIETY[@]}"; do
    opis="${PAKIETY[$pakiet]}"
    
    echo -e "\n${BLUE}➔ Zapowiedź:${NC} Przygotowanie do obsługi: ${YELLOW}$pakiet${NC} (${opis})"
    
    # Sprawdzenie czy pakiet już istnieje w bazie danych dpkg
    if dpkg-query -W -f='${Status}' "$pakiet" 2>/dev/null | grep -q "ok installed"; then
        echo -e "   Status: Pakiet jest już obecny w systemie. Uruchamiam próbę aktualizacji (upgrade)..."
        # Próba aktualizacji istniejącego pakietu
        if apt install --only-upgrade -y "$pakiet" > /dev/null 2>&1; then
            echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet zweryfikowany/zaktualizowany pomyślnie.${NC}"
        else
            echo -e "   ${RED}[BŁĄD INSTALACJI] Wystąpił problem podczas aktualizacji pakietu $pakiet.${NC}"
        fi
    else
        echo -e "   Status: Pakiet nie jest zainstalowany. Rozpoczynam instalację od zera..."
        # Instalacja nowego pakietu
        if apt install -y "$pakiet" > /dev/null 2>&1; then
            echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet został pomyślnie zainstalowany.${NC}"
        else
            echo -e "   ${RED}[BŁĄD INSTALACJI] Nie udało się zainstalować pakietu $pakiet.${NC}"
        fi
    fi
done

# KROK 3: Automatyczna konfiguracja aliasów (skrótów dla bat i eza) w profilu użytkownika
echo -e "\n${YELLOW}[KROK 3] Konfiguracja wygodnych skrótów (aliasów) dla Basha...${NC}"

# Ustalamy folder domowy prawdziwego użytkownika, który uruchomił skrypt przez sudo
PRAWDZIWY_USER=${SUDO_USER:-$USER}
BASHRC_PATH="/home/$PRAWDZIWY_USER/.bashrc"

# Jeśli skrypt odpalił bezpośredni root bez sudo, użyj jego .bashrc
if [ "$PRAWDZIWY_USER" = "root" ]; then
    BASHRC_PATH="/root/.bashrc"
fi

if [ -f "$BASHRC_PATH" ]; then
    # Dodanie aliasu dla bat (z batcat na bat)
    if ! grep -q "alias bat=" "$BASHRC_PATH"; then
        echo "alias bat='batcat'" >> "$BASHRC_PATH"
        echo -e "   -> Dodano skrót: wpisanie 'bat' uruchomi program batcat."
    fi
    
    # Dodanie aliasu dla eza (z eza na ładniejsze ls)
    if ! grep -q "alias ls=" "$BASHRC_PATH" | grep -q "eza"; then
        echo "alias ls='eza --icons --group-directories-first'" >> "$BASHRC_PATH"
        echo -e "   -> Dodano skrót: komenda 'ls' będzie teraz kolorowa i pokaże ikony dzięki eza."
    fi
    
    # Przeładowanie uprawnień pliku na właściwego użytkownika
    chown "$PRAWDZIWY_USER:$PRAWDZIWY_USER" "$BASHRC_PATH" || true
    echo -e "${GREEN}[SUKCES] Skróty zostały pomyślnie dopisane do Twojego pliku .bashrc.${NC}"
else
    echo -e "${RED}[OSTRZEŻENIE] Nie znaleziono pliku .bashrc dla użytkownika $PRAWDZIWY_USER. Pomiń konfigurację aliasów.${NC}"
fi

echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}ZAKOŃCZONO! Wszystkie wybrane narzędzia zostały przetworzone.${NC}"
echo -e "Aby nowe skróty 'bat' oraz kolorowe 'ls' zaczęły działać,"
echo -e "zamknij ten terminal i otwórz go ponownie (lub wpisz komendę: source ~/.bashrc)"
echo -e "${BLUE}======================================================================${NC}"
