#!/bin/bash

# Script de instalación para Servidor Linux y Administración de Git
# Creado por Gemini CLI

set -e

echo "=== Iniciando instalación de herramientas de servidor y Git ==="

# 1. Actualización del sistema
echo "--- Actualizando el sistema ---"
sudo apt update && sudo apt upgrade -y

# 2. Instalación de herramientas esenciales
echo "--- Instalando herramientas esenciales ---"
sudo apt install -y \
    git \
    vim \
    curl \
    wget \
    build-essential \
    unzip \
    htop \
    software-properties-common

# 3. Administración y Seguridad
echo "--- Configurando seguridad y administración ---"
sudo apt install -y openssh-server fail2ban ufw

# Configurar Firewall (UFW)
echo "--- Configurando el Firewall ---"
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
# Habilitar firewall de forma no interactiva
echo "y" | sudo ufw enable

# 4. Servidor Web (Nginx)
echo "--- Instalando Nginx ---"
sudo apt install -y nginx
sudo systemctl enable nginx
sudo systemctl start nginx

# 5. Configuración de Git
echo "--- Configurando Git ---"
# Aquí podrías pedir datos al usuario, pero pondremos valores por defecto o placeholders
git config --global core.editor "vim"
git config --global init.defaultBranch "main"

# 6. Preparación para administrar Git (Repositorios Centralizados)
echo "--- Preparando entorno para repositorios Git ---"
# Crear un directorio base para repositorios compartidos si se desea
sudo mkdir -p /srv/git
sudo chown $USER:$USER /srv/git

# 7. Opcional: Docker (Muy útil para administración de servidores)
echo "--- ¿Deseas instalar Docker? (s/n) ---"
# Como es un script automatizado, lo instalaremos por defecto para mayor utilidad
sudo apt install -y docker.io docker-compose
sudo usermod -aG docker $USER

echo "===================================================="
echo " Instalación completada con éxito."
echo " - SSH activo y protegido con fail2ban."
echo " - Nginx funcionando."
echo " - Git configurado y directorio /srv/git listo."
echo " - Docker instalado (reinicia sesión para usarlo sin sudo)."
echo "===================================================="
echo "Próximos pasos:"
echo "1. Configura tu identidad: git config --global user.name 'Tu Nombre'"
echo "2. Configura tu email: git config --global user.email 'tu@email.com'"
echo "===================================================="
