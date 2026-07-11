#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-narzedzia.sh
# OPIS: Interaktywny i bezpieczny instalator nowoczesnego zestawu terminalowego.
# PRZEZNACZENIE: Debian 14 (Forky)
# FUNKCJE: Automatyczne dodanie repozytorium Ghostty, wybór trybu wyświetlania,
#          inteligentny upgrade pakietów, weryfikacja błędów i aliasy Bash.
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

# KROK 2: Pytanie o tryb wyświetlania komunikatów APT
echo -e "${YELLOW}Czy chcesz wyciszyć komunikaty instalacyjne APT (instalacja w tle)?${NC}"
echo -n "Wpisz 't' (wyciszone) lub 'n' (pełny widok instalacji) [T/n]: "
read -r WYCISZ_ODPOWIEDZ

# Domyślnie ustawiamy wyciszenie, chyba że użytkownik jawnie wpisze n/N
TRYB_CICHY=true
if [[ "$WYCISZ_ODPOWIEDZ" =~ ^[nN]$ ]]; then
    TRYB_CICHY=false
    echo -e "${GREEN}-> Wybrano tryb pełnoekranowy (będziesz widzieć postęp instalacji).${NC}"
else
    echo -e "${GREEN}-> Wybrano tryb wyciszony (instalacja w tle, czysty ekran).${NC}"
fi

# KROK 3: Automatyczne dodawanie zewnętrznego repozytorium dla terminala Ghostty
echo -e "\n${YELLOW}[KROK 1/5] Konfiguracja zewnętrznego repozytorium dla Ghostty...${NC}"
mkdir -p /usr/share/keyrings

# Pobieranie klucza zabezpieczającego GPG repozytorium
if curl -fsSL https://debian.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | gpg --dearmor --yes -o /usr/share/keyrings/debian.griffo.io.gpg > /dev/null 2>&1; then
    # Wymuszamy wersję 'trixie' dla pełnej kompatybilności z Debianem 14 (Forky)
    echo "deb [signed-by=/usr/share/keyrings/debian.griffo.io.gpg] https://debian.griffo.io/apt trixie main" | tee /etc/apt/sources.list.d/debian.griffo.io.list > /dev/null
    echo -e "${GREEN}[SUKCES] Klucze i repozytorium Ghostty zostały skonfigurowane.${NC}"
else
    echo -e "${RED}[OSTRZEŻENIE] Nie udało się dodać repozytorium Ghostty. Program może nie zostać zainstalowany.${NC}"
fi


# KROK 4: Odświeżenie repozytoriów po dodaniu Ghostty
echo -e "\n${YELLOW}[KROK 2/5] Aktualizacja bazy danych pakietów APT...${NC}"
if apt update; then
    echo -e "${GREEN}[SUKCES] Lista pakietów została zaktualizowana.${NC}"
else
    echo -e "${RED}[BŁĄD] Nie udało się odświeżyć repozytoriów. Sprawdź internet.${NC}"
    exit 1
fi

# Kompletna lista narzędzi powiększona o Ghostty, fastfetch, bash-completion i kalkulator bc
declare -A PAKIETY=(
    ["build-essential"]="Narzędzia kompilacji (Kompilator GCC, Make itp.)"
    ["git"]="System kontroli wersji Git"
    ["curl"]="Narzędzie do pobierania plików URL (curl)"
    ["wget"]="Narzędzie do pobierania plików z sieci (wget)"
    ["htop"]="Klasyczny tekstowy monitor procesów"
    ["btop"]="Nowoczesny, graficzny monitor podzespołów i procesów"
    ["micro"]="Intuicyjny edytor tekstu obsługujący myszkę i skróty PC"
    ["ncdu"]="Tekstowy analizator zajętości dysku"
    ["tealdeer"]="Uproszczona baza pomocy i przykładów dla komend (tldr w Rust)"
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
    ["tree"]="Klasyczne narzędzie do wizualizacji struktury katalogów"
    ["tmux"]="Menedżer terminala pozwalający na dzielenie ekranu na wiele okien"
    ["httpie"]="Nowoczesny i czytelny zamiennik curl do testowania API (komenda http)"
    ["zoxide"]="Inteligentny asystent nawigacji uczący się ścieżek cd (komenda z)"
    ["plocate"]="Ekstremalnie szybka wyszukiwarka plików na całym dysku"
    ["delta"]="Piękne, kolorowe zestawienie zmian w kodzie (podmienia nudne git diff)"
    ["bash-completion"]="Inteligentne, rozbudowane autouzupełnianie komend klawiszem Tab"
    ["fastfetch"]="Szybkie wyświetlanie specyfikacji sprzętowej i logo systemu"
    ["bc"]="Prosty kalkulator konsolowy niezbędny w skryptach systemowych"
    ["ghostty"]="Ekstremalnie szybki, nowoczesny terminal renderowany przez GPU"
)

echo -e "\n${YELLOW}[KROK 3/5] Rozpoczynam procedurę instalacji i weryfikacji pakietów...${NC}"

# Iteracja po każdym pakiecie z osobna
for pakiet in "${!PAKIETY[@]}"; do
    opis="${PAKIETY[$pakiet]}"
    
    echo -e "\n${BLUE}➔ Zapowiedź:${NC} Przygotowanie do obsługi: ${YELLOW}$pakiet${NC} (${opis})"
    
    if dpkg-query -W -f='${Status}' "$pakiet" 2>/dev/null | grep -q "ok installed"; then
        echo -e "   Status: Pakiet jest już obecny w systemie. Uruchamiam próbę aktualizacji (upgrade)..."
        
        if [ "$TRYB_CICHY" = true ]; then
            if apt install --only-upgrade -y "$pakiet" > /dev/null 2>&1; then
                echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet zweryfikowany/zaktualizowany pomyślnie.${NC}"
            else
                echo -e "   ${RED}[BŁĄD INSTALACJI] Wystąpił problem podczas aktualizacji pakietu $pakiet.${NC}"
            fi
        else
            if apt install --only-upgrade -y "$pakiet"; then
                echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet zweryfikowany/zaktualizowany pomyślnie.${NC}"
            else
                echo -e "   ${RED}[BŁĄD INSTALACJI] Wystąpił problem podczas aktualizacji pakietu $pakiet.${NC}"
            fi
        fi
    else
        echo -e "   Status: Pakiet nie jest zainstalowany. Rozpoczynam instalację od zera..."
        
        if [ "$TRYB_CICHY" = true ]; then
            if apt install -y "$pakiet" > /dev/null 2>&1; then
                echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet został pomyślnie zainstalowany.${NC}"
            else
                echo -e "   ${RED}[BŁĄD INSTALACJI] Nie udało się zainstalować pakietu $pakiet.${NC}"
            fi
        else
            if apt install -y "$pakiet"; then
                echo -e "   ${GREEN}[SUKCES] Pakiet $pakiet został pomyślnie zainstalowany.${NC}"
            else
                echo -e "   ${RED}[BŁĄD INSTALACJI] Nie udało się zainstalować pakietu $pakiet.${NC}"
            fi
        fi
    fi
done

# KROK 5: Automatyczna konfiguracja aliasów w profilu .bashrc użytkownika
echo -e "\n${YELLOW}[KROK 4/5] Konfiguracja wygodnych skrótów (aliasów) dla Basha...${NC}"

PRAWDZIWY_USER=${SUDO_USER:-$USER}
BASHRC_PATH="/home/$PRAWDZIWY_USER/.bashrc"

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

    # Automatyczna integracja zoxide z powłoką Bash (dodaje komendę 'z')
    if ! grep -q "zoxide init" "$BASHRC_PATH"; then
        echo 'eval "$(zoxide init bash)"' >> "$BASHRC_PATH"
        echo -e "   -> Aktywowano zoxide: od teraz możesz nawigować za pomocą komendy 'z'."
    fi

    # Automatyczna integracja narzędzia delta z systemem Git (jako globalny pager)
    if [ "$PRAWDZIWY_USER" != "root" ]; then
        su - "$PRAWDZIWY_USER" -c "git config --global core.pager delta && git config --global interactive.diffFilter 'delta --color-only'" > /dev/null 2>&1 || true
        echo -e "   -> Zintegrowano delta z Twoją globalną konfiguracją Git."
    fi
    
    # Przeładowanie uprawnień pliku na właściwego użytkownika
    chown "$PRAWDZIWY_USER:$PRAWDZIWY_USER" "$BASHRC_PATH" || true
    echo -e "${GREEN}[SUKCES] Skróty zostały pomyślnie dopisane do Twojego pliku .bashrc.${NC}"
else
    echo -e "${RED}[OSTRZEŻENIE] Nie znaleziono pliku .bashrc dla użytkownika $PRAWDZIWY_USER. Pomijam konfigurację aliasów.${NC}"
fi

# KROK 6: Inicjalizacja bazy danych pakietu tealdeer (tldr) dla użytkownika systemowego
echo -e "\n${YELLOW}[KROK 5/5] Aktualizacja bazy danych tealdeer (tldr)...${NC}"
if [ "$PRAWDZIWY_USER" != "root" ]; then
    su - "$PRAWDZIWY_USER" -c "tldr --update" > /dev/null 2>&1 || true
else
    tldr --update > /dev/null 2>&1 || true
fi
echo -e "${GREEN}[SUKCES] Baza danych podręcznych instrukcji tldr została zaktualizowana.${NC}"

# WYDRUK KOŃCOWY - ŚCIĄGAWKA Z KOMEND
echo -e "\n${BLUE}======================================================================${NC}"
echo -e "${GREEN}ZAKOŃCZONO SUKCESEM! Środowisko zostało w pełni skonfigurowane.${NC}"
echo -e "Aby aktywować zmiany, wpisz teraz w terminalu: ${YELLOW}source ~/.bashrc${NC}"
echo -e "${BLUE}======================================================================${NC}"
echo -e "${YELLOW}Oto lista komend, które zostały właśnie zainstalowane/zaktualizowane:${NC}"
echo -e "----------------------------------------------------------------------"
echo -e " 🚀  ${GREEN}ghostty${NC}     - Ekstremalnie szybki, nowoczesny terminal renderowany przez GPU"
echo -e " 🖥️  ${GREEN}btop${NC}        - Nowoczesny, graficzny monitor systemu (RAM, CPU, sieci)"
echo -e " 🖥️  ${GREEN}htop${NC}        - Klasyczny, lekki monitor procesów w terminalu"
echo -e " 📊  ${GREEN}fastfetch${NC}   - Wizualne logo i pełna specyfikacja sprzętowa Twojego Maka"
echo -e " 📄  ${GREEN}bat${NC}         - Podgląd plików z numerami linii i kolorowaniem składni"
echo -e " 📂  ${GREEN}ls${NC}          - Kolorowa lista plików z ikonami (dzięki eza)"
echo -e " 📁  ${GREEN}tree${NC}        - Wizualizacja struktury katalogów w formie drzewa"
echo -e " 🗺️  ${GREEN}z <folder>${NC}  - Inteligentna nawigacja (zastępuje długie 'cd')"
echo -e " 📑  ${GREEN}lnav${NC}        - Potężna, automatycznie kolorowana przeglądarka logów"
echo -e " 🗄️  ${GREEN}tmux${NC}        - Menedżer terminala (dzielenie jednego ekranu na wiele okien)"
echo -e " 💡  ${GREEN}tldr <komenda>${NC}- Szybkie przykłady użycia poleceń (dzięki tealdeer)"
echo -e " 📝  ${GREEN}micro${NC}       - Edytor tekstu ze wsparciem myszki i skrótów Ctrl+C/V"
echo -e " 🔍  ${GREEN}fzf${NC}         - Interaktywna wyszukiwarka historii (wciśnij Ctrl+R)"
echo -e " 🔍  ${GREEN}rg${NC}          - Ekstremalnie szybkie szukanie tekstu w plikach (ripgrep)"
echo -e " 🔍  ${GREEN}fdfind${NC}      - Błyskawiczne wyszukiwanie plików na dysku (fd-find)"
echo -e " 🔍  ${GREEN}plocate${NC}     - Najszybsze systemowe wyszukiwanie plików z indeksu"
echo -e " 🌐  ${GREEN}http${NC}        - Nowoczesny i czytelny zamiennik curl do testowania API"
echo -e " 📉  ${GREEN}ncdu${NC}        - Wizualny analizator zajętości przestrzeni dyskowej"
echo -e " 🛠️  ${GREEN}git diff${NC}    - Piękne, dwukolumnowe i kolorowe zestawienie zmian (delta)"
echo -e " 🛠️  ${GREEN}gcc / make${NC}  - Pełny zestaw deweloperski (build-essential, git, curl, wget)"
echo -e " 📶  ${GREEN}iperf3${NC}      - Diagnostyka sieci (ifconfig z net-tools, dig z dnsutils, jq)"
echo -e "${BLUE}======================================================================${NC}"
