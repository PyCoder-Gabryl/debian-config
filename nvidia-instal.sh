#!/bin/bash

# Sprawdzenie uprawnień roota
if [ "$EUID" -ne 0 ]; then 
  echo "Uruchom skrypt z użyciem sudo: sudo ./install_nvidia.sh"
  exit
fi

echo "--- Sprawdzanie i instalacja sterowników NVIDIA ---"

# 1. Dodanie/weryfikacja repozytoriów non-free i contrib
echo "Weryfikacja repozytoriów..."
sed -i 's/main$/main contrib non-free/g' /etc/apt/sources.list
sed -i 's/main$/main contrib non-free/g' /etc/apt/sources.list.d/*.list 2>/dev/null

# 2. Aktualizacja listy pakietów
apt update

# 3. Instalacja niezbędnych narzędzi do wykrycia sprzętu
apt install -y pciutils

# 4. Sprawdzenie czy karta NVIDIA jest obecna
if ! lspci | grep -i nvidia > /dev/null; then
    echo "Nie znaleziono karty NVIDIA w systemie. Przerywam."
    exit 1
fi

# 5. Instalacja sterownika
# Używamy metapakietu nvidia-driver, który dobierze najnowszą wersję wspieraną przez Debiana
echo "Instalacja/aktualizacja sterowników NVIDIA..."
apt install -y nvidia-driver firmware-linux-nonfree

# 6. Informacja o zakończeniu
echo "--- Gotowe! ---"
echo "Zalecany restart komputera, aby sterownik załadował się poprawnie."
echo "Czy chcesz zrestartować teraz? (y/n)"
read answer
if [ "$answer" = "y" ]; then
    reboot
fi