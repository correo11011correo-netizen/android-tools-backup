#!/bin/bash

# Script de Instalación de Waydroid para Control Total de Desarrollo
# Optimizador para Ubuntu 22.04 y Wayland

set -e

echo "--- 📦 Instalando dependencias y configurando repositorio ---"
sudo apt-get update
sudo apt-get install -y curl ca-certificates

# Añadir repositorio de Waydroid
export DISTRO=$(lsb_release -sc)
curl -s https://repo.waydroid.net | sudo bash

echo "--- 🛠️ Instalando Waydroid ---"
sudo apt-get install -y waydroid

echo "--- 🚀 Inicializando Waydroid (Imagen VANILLA - La más liviana) ---"
# Usamos la imagen VANILLA para evitar el bloatware de Google y maximizar rendimiento
sudo waydroid init -s VANILLA

echo "--- ⚙️ Configurando el servicio ---"
sudo systemctl enable --now waydroid-container

echo "--- ✅ INSTALACIÓN COMPLETADA ---"
echo ""
echo "Para iniciar la interfaz de Android, busca 'Waydroid' en tu menú de aplicaciones o ejecuta: waydroid show-full-ui"
echo ""
echo "--- 📱 GUÍA DE CONTROL TOTAL (ADB) ---"
echo "1. Abre Waydroid."
echo "2. Habilita el ADB interno ejecutando en tu terminal Linux:"
echo "   sudo waydroid shell settings put global adb_enabled 1"
echo ""
echo "3. Conecta tu ADB local:"
echo "   ~/Android/Sdk/platform-tools/adb connect 192.168.24.129:5555"
echo ""
echo "4. Para ver logs en tiempo real:"
echo "   ~/Android/Sdk/platform-tools/adb logcat"
echo ""
echo "5. Para instalar tu APK:"
echo "   ~/Android/Sdk/platform-tools/adb install /ruta/a/tu/app.apk"
echo ""
