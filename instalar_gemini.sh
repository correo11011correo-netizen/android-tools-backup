#!/bin/bash

set -e

echo "🔍 Actualizando paquetes..."
sudo apt update -y && sudo apt upgrade -y

echo "📦 Instalando dependencias necesarias..."
sudo apt install -y curl wget unzip python3 python3-pip git

echo "⬇️ Descargando Gemini CLI..."
# Usamos pip para instalar el paquete oficial
pip3 install --upgrade google-generativeai

echo "✅ Verificando instalación..."
python3 -c "import google.generativeai; print('Gemini CLI instalado correctamente ✅')"

echo "⚙️ Configuración inicial..."
# Aquí puedes exportar tu API key como variable de entorno
# Sustituye TU_API_KEY por tu clave real
echo 'export GOOGLE_API_KEY="TU_API_KEY"' >> ~/.bashrc
source ~/.bashrc

echo "🚀 Instalación y configuración completadas."
