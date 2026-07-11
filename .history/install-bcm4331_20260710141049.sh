#!/bin/bash

# ==============================================================================
# Dedykowany instalator sterownika własnościowego Broadcom wl dla BCM4331
# Przeznaczony dla komputerów Apple Mac działających pod kontrolą Debiana Forky
# ==============================================================================

# Zatrzymanie skryptu w przypadku napotkania jakiegokolwiek błędu
set -eu

# Sprawdzenie uprawnień administratora (wymagane root / sudo)
if [ "$EUID" -ne 0 ]; then
    echo "BŁĄD: Uruchom ten skrypt przy użyciu sudo: sudo ./install-bcm4331.sh"
    exit 1
fi

echo "======================================================================"
echo "   BUDOWANIE STEROWNIKA BROADCOM STA (WL) DLA KARTY BCM4331"
echo "======================================================================"

# KROK 1: Instalacja nagłówków jądra (headers) oraz kompilatora
# Są one niezbędne, ponieważ pakiet DKMS musi skompilować moduł 'wl' pod Twoje jądro.
echo -e "\n[1/4] Instalacja nagłówków jądra Linux i narzędzi budowania..."
apt update
apt install -y linux-image-amd64 linux-headers-amd64 dkms

# KROK 2: Instalacja oficjalnego sterownika z repozytoriów non-free
# Pakiet dkms automatycznie wykryje instalację i rozpocznie kompilację modułu 'wl'.
echo -e "\n[2/4] Pobieranie i kompilacja sterownika broadcom-sta-dkms..."
apt install -y broadcom-sta-dkms

# KROK 3: Wyłączenie (blacklist) konfliktowych sterowników open-source
# Sterowniki b43, brcmfmac czy bcma potrafią blokować oficjalny moduł Broadcom.
echo -e "\n[3/4] Blokowanie konfliktowych modułów otwartych..."
modprobe -r b43 || true
modprobe -r brcmsmac || true
modprobe -r brcmfmac || true
modprobe -r bcma || true

# KROK 4: Ładowanie nowego, skompilowanego sterownika własnościowego 'wl'
echo -e "\n[4/4] Aktywacja nowego sterownika w systemie..."
modprobe wl

echo "======================================================================"
echo "SUKCES! Sterownik 'wl' został pomyślnie załadowany."
echo "Sprawdź za moment w środowisku XFCE, czy ikona sieci bezprzewodowej"
echo "zaczęła wyszukiwać Twoją sieć Wi-Fi."
echo "======================================================================"
