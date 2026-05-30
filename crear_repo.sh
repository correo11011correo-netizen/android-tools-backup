#!/bin/bash
# Script para crear una nueva repo en GitHub y subir contenido
# Pide solo: nombre de repo y token
# Usa la carpeta actual como contenido

# Pedir datos
read -p "Nombre de la nueva repo: " REPO_NAME
read -p "Token de GitHub: " TOKEN

# Configuración
USER="correo11011correo-netizen"
REPO_URL="https://$TOKEN@github.com/$USER/$REPO_NAME.git"

# Inicializar repo en carpeta actual
git init
git config user.email "bot@local"
git config user.name "AutoCommitBot"

# Commit inicial
git add .
git commit -m "Commit inicial automático para $REPO_NAME"

# Crear rama main
git branch -M main

# Push al remoto
git remote add origin $REPO_URL
git push -u origin main

echo "✅ Repo $REPO_NAME creada y subida con éxito desde la carpeta actual."
