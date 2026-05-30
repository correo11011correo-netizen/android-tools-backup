#!/bin/bash
# Script para crear una rama nueva y subir cambios al remoto
# Solo pide el token de GitHub, todo lo demás se configura solo

# Pedir token
read -p "Ingresa tu GitHub Token: " TOKEN

# Configuración
REPO_URL="https://github.com/correo11011correo-netizen/inventario-pro.git"
NEW_BRANCH="update-$(date +%Y%m%d%H%M)"

# Configurar identidad de Git automáticamente
git config user.email "bot@local"
git config user.name "AutoCommitBot"

# Crear rama nueva en local
git checkout -b $NEW_BRANCH

# Agregar cambios
git add .
git commit -m "Actualización automática en rama $NEW_BRANCH"

# Push usando token
git push https://$TOKEN@github.com/correo11011correo-netizen/inventario-pro.git $NEW_BRANCH

echo "✅ Rama $NEW_BRANCH creada y subida con éxito."
