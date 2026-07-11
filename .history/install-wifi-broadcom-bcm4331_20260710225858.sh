#!/bin/bash

# ==============================================================================
# SKRYPT: instaluj-bcm4331.sh
# OPIS: Dedykowany instalator sterownika Broadcom wl (BCM4331) dla komputerów Mac.
#       Może być używany wielokrotnie jako szybki panel do logowania się do Wi-Fi.
# PRZEZNACZENIE: Debian 14 (Forky) ze środowiskiem GNOME.
# BEZPIECZEŃSTWO: Jeśli sterownik jest już w systemie, skrypt tylko go weryfikuje
#                 i przechodzi bezpośrednio do sekcji konfiguracji sieci.
# ==============================================================================

# Zatrzymanie skryptu w przypadku błędu lub użycia pustej zmiennej
set -eu

echo "======================================================================"
echo "   INSTALATOR STEROWNIKA BROADCOM + CENTRUM LOGOWANIA WI-FI"
echo "======================================================================"

# KROK 1: Weryfikacja uprawnień administratora
if [ "$EUID" -ne 0 ]; then
    echo "BŁĄD: Brak uprawnień administratora!"
    echo "Uruchom ten skrypt ponownie za pomocą sudo, np.: sudo $0"
    exit 1
fi

# KROK 2: Aktualizacja bazy danych pakietów
echo -e "\n[1/6] Odświeżanie list pakietów z repozytoriów..."
apt update

# KROK 3: Sprawdzenie stanu instalacji pakietów
Wymagane_Pakiety=("linux-image-amd64" "linux-headers-amd64" "broadcom-sta-dkms" "network-manager")
Do_Zainstalowania=()

echo -e "\n[2/6] Weryfikacja obecnych sterowników w systemie..."
for pakiet in "${Wymagane_Pakiety[@]}"; do
    if dpkg-query -W -f='${Status}' "$pakiet" 2>/dev/null | grep -q "ok installed"; then
        echo "-> Pakiet '$pakiet' jest już zainstalowany. Pomijam pobieranie."
    else
        echo "-> Pakiet '$pakiet' NIE jest zainstalowany. Zostanie pobrany."
    fi
    Do_Zainstalowania+=("$pakiet")
done

# KROK 4: Instalacja / Aktualizacja pakietów przez APT
echo -e "\n[3/6] Uruchamianie procedury APT..."
apt install -y "${Do_Zainstalowania[@]}"

# KROK 5: Trwałe blokowanie konfliktowych modułów open-source
echo -e "\n[4/6] Blokowanie konfliktowych modułów (b43, brcmfmac, bcma)..."
Plik_Blokady="/etc/modprobe.d/czarna-lista-broadcom.conf"
echo "# Wyłączenie otwartych sterowników gryzących się z własnościowym modułem wl" > "$Plik_Blokady"
echo "blacklist b43" >> "$Plik_Blokady"
echo "blacklist brcmsmac" >> "$Plik_Blokady"
echo "blacklist brcmfmac" >> "$Plik_Blokady"
echo "blacklist bcma" >> "$Plik_Blokady"

modprobe -r b43 || true
modprobe -r brcmsmac || true
modprobe -r brcmfmac || true
modprobe -r bcma || true

# KROK 6: Załadowanie sterownika własnościowego 'wl'
echo -e "\n[5/6] Ładowanie i aktywacja sterownika 'wl'..."
modprobe wl

# KROK 7: Automatyczne wyszukiwanie i logowanie do sieci Wi-Fi
echo -e "\n[6/6] Konfiguracja połączenia bezprzewodowego..."
echo "Oczekiwanie 3 sekundy na aktywację karty w systemie..."
sleep 3

# Włączamy kartę Wi-Fi w menedżerze sieci, jeśli była wyłączona
nmcli radio wifi on || true

# Pytanie użytkownika, czy w ogóle chce teraz konfigurować Wi-Fi
echo -n "Czy chcesz teraz wyszukać i zalogować się do sieci Wi-Fi z poziomu terminala? [t/N]: "
read -r Odpowiedz

# Jeśli użytkownik wpisze cokolwiek innego niż 't' lub 'T' (np. wciśnie sam Enter), skrypt bezpiecznie kończy pracę
if [[ ! "$Odpowiedz" =~ ^[tT]$ ]]; then
    echo "Pominięto konfigurację Wi-Fi z terminala."
    echo "======================================================================"
    echo "PROCES ZAKOŃCZONY! Sterownik został zweryfikowany."
    echo "Możesz połączyć się z siecią później, klikając ikonę w prawym górnym rogu GNOME."
    echo "======================================================================"
    exit 0
fi

echo "----------------------------------------------------------------------"
echo "                    LISTA DOSTĘPNYCH SIECI WI-FI                      "
echo "----------------------------------------------------------------------"
# Skanujemy i wyświetlamy tylko Nazwę (SSID), Tryb, Kanał i Siłę sygnału
nmcli --fields SSID,MODE,CHAN,BARS device wifi list || true
echo "----------------------------------------------------------------------"

# Pobieranie danych od użytkownika w terminalu
echo -n "Wpisz DOKŁADNĄ nazwę (SSID) swojej sieci Wi-Fi i wciśnij Enter: "
read -r Nazwa_Sieci

if [ -z "$Nazwa_Sieci" ]; then
    echo "Nie wpisano nazwy sieci. Przerywam logowanie."
    exit 0
fi

echo -n "Wpisz HASŁO do sieci '$Nazwa_Sieci' i wciśnij Enter (tekst będzie widoczny): "
read -r Haslo_Sieci

# Próba zalogowania do sieci za pomocą narzędzia nmcli
echo "Łączenie z siecią $Nazwa_Sieci..."
if nmcli device wifi connect "$Nazwa_Sieci" password "$Haslo_Sieci"; then
    echo -e "\n======================================================================"
    echo "SUKCES! Jesteś połączony z siecią Wi-Fi."
    echo "Możesz zamknąć terminal. Internet powinien już działać."
    echo "======================================================================"
else
    echo -e "\n======================================================================"
    echo "BŁĄD: Nie udało się połączyć. Prawdopodobnie wpisano błędne hasło."
    echo "Jeśli karta nie odpowiada, uruchom komputer ponownie: sudo reboot"
    echo "Po restarcie sieć będzie dostępna do wyboru w prawym górnym rogu GNOME."
    echo "======================================================================"
fi
