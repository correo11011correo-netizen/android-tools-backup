#!/bin/bash

# ==============================================================================
# Instalador Avanzado y Robusto del Sistema de Bot y Dashboard (WhatsApp/Meta)
# ==============================================================================
# Características de esta versión:
# - Detector de dependencias del sistema y librerías faltantes.
# - Instalación de dependencias ANTES de solicitar datos al usuario.
# - Configuración automática de entornos virtuales y librerías Python.
# - Despliegue completo de Apache (Proxy Inverso), Gunicorn y Systemd.
# - Generación opcional de certificados SSL con Certbot.
# ==============================================================================

set -e # Detener script si hay errores críticos

# --- Colores para los mensajes ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}======================================================================${NC}"
echo -e "${CYAN}🚀 INICIANDO INSTALADOR AVANZADO DEL BOT & DASHBOARD (WHATSAPP/META) 🚀${NC}"
echo -e "${CYAN}======================================================================${NC}\n"

# Asegurar privilegios de root
if [ "$EUID" -ne 0 ]; then
  echo -e "${RED}Por favor, ejecuta este script como root (usando sudo).${NC}"
  exit 1
fi

# ==============================================================================
# FASE 1: DETECCIÓN E INSTALACIÓN DE DEPENDENCIAS DEL SISTEMA
# ==============================================================================
echo -e "${GREEN}[1/8] Verificando e instalando dependencias del sistema...${NC}"

# Lista de paquetes requeridos en Ubuntu/Debian
REQUIRED_PACKAGES=(
    "apache2"
    "python3"
    "python3-pip"
    "python3-venv"
    "certbot"
    "python3-certbot-apache"
    "sqlite3"
    "curl"
    "git"
)

# Detectar gestor de paquetes (apt)
if command -v apt-get >/dev/null 2>&1; then
    PKG_MANAGER="apt-get"
    echo -e "${YELLOW}Actualizando repositorios (apt update)...${NC}"
    $PKG_MANAGER update -y -qq
else
    echo -e "${RED}Este script está optimizado para sistemas basados en Debian/Ubuntu (apt).${NC}"
    echo -e "${RED}Instala las dependencias manualmente e intenta de nuevo.${NC}"
    exit 1
fi

# Verificar e instalar paquetes faltantes
for pkg in "${REQUIRED_PACKAGES[@]}"; do
    if dpkg -s "$pkg" >/dev/null 2>&1; then
        echo -e "  ✅ $pkg ya está instalado."
    else
        echo -e "  ⏳ Instalando $pkg..."
        $PKG_MANAGER install -y -qq "$pkg"
        echo -e "  ✅ $pkg instalado."
    fi
done

# Habilitar módulos de Apache necesarios
echo -e "${YELLOW}Habilitando módulos de Apache (proxy, proxy_http, rewrite, ssl)...${NC}"
a2enmod proxy proxy_http rewrite ssl >/dev/null 2>&1 || true

# ==============================================================================
# FASE 2: RECOLECCIÓN DE DATOS DEL USUARIO
# ==============================================================================
echo -e "\n${GREEN}[2/8] Configuración del Entorno (Variables necesarias)${NC}"
echo -e "${YELLOW}Ahora que el sistema está listo, necesitamos configurar tu bot.${NC}"

read -p "👉 Dominio principal del Dashboard (ej. midominio.com): " MAIN_DOMAIN
read -p "👉 Dominio de la API/Webhook (ej. api.midominio.com): " API_DOMAIN
read -p "👉 Token de Verificación (Para Meta Webhook, invéntate uno seguro): " VERIFY_TOKEN
read -p "👉 Token de Acceso de WhatsApp Business API (Meta): " WHATSAPP_TOKEN
read -p "👉 ID del Número de Teléfono (Phone ID en Meta): " PHONE_ID
read -p "👉 Número de teléfono predeterminado para pruebas (con código de país, ej. 54911...): " DEFAULT_TEST_NUMBER

# Variables internas
APP_DIR="/opt/whatsapp-bot"
WEB_ROOT="/var/www/$MAIN_DOMAIN/public_html"
USER="www-data"

# ==============================================================================
# FASE 3: CREACIÓN DE ESTRUCTURA DE DIRECTORIOS
# ==============================================================================
echo -e "\n${GREEN}[3/8] Creando estructura de directorios en el servidor...${NC}"
mkdir -p "$WEB_ROOT/dashboard"
mkdir -p "$APP_DIR/webhook-proxy"
mkdir -p "$APP_DIR/bot-engine/database"
mkdir -p "$APP_DIR/bot-engine/flows"
echo -e "  ✅ Directorios creados en $APP_DIR y $WEB_ROOT."

# ==============================================================================
# FASE 4: COPIA DE ARCHIVOS Y ADAPTACIÓN DE CÓDIGO
# ==============================================================================
echo -e "\n${GREEN}[4/8] Desplegando código fuente de la aplicación...${NC}"

# Validar que estemos ejecutando el script desde el directorio correcto
if [ ! -d "frontend" ] || [ ! -d "bot_core" ]; then
    echo -e "${RED}Error: Ejecuta este script desde la raíz del proyecto donde están las carpetas 'frontend', 'bot_core', etc.${NC}"
    exit 1
fi

cp -r frontend/* "$WEB_ROOT/dashboard/"
cp backend/app.py "$APP_DIR/webhook-proxy/"
cp bot_core/* "$APP_DIR/bot-engine/" 2>/dev/null || true

# Modificar dinámicamente la URL de la API en el frontend (script.js)
echo -e "${YELLOW}Vinculando el Frontend con el nuevo dominio API ($API_DOMAIN)...${NC}"
sed -i "s|https://api.automatizacion-whatsapp.com/dashboard/api|https://$API_DOMAIN/dashboard/api|g" "$WEB_ROOT/dashboard/script.js"

# ==============================================================================
# FASE 5: CONFIGURACIÓN DE PYTHON (Entornos Virtuales y Librerías)
# ==============================================================================
echo -e "\n${GREEN}[5/8] Configurando Python y aislando dependencias (venv)...${NC}"

# 1. Configurar Proxy Webhook (Puerto 5000)
echo -e "  ⏳ Instalando entorno para Webhook Proxy..."
python3 -m venv "$APP_DIR/webhook-proxy/venv"
"$APP_DIR/webhook-proxy/venv/bin/pip" install --upgrade pip -q
"$APP_DIR/webhook-proxy/venv/bin/pip" install flask requests gunicorn -q

# 2. Configurar Bot Engine Core (Puerto 5001)
echo -e "  ⏳ Instalando entorno para Bot Engine..."
python3 -m venv "$APP_DIR/bot-engine/venv"
"$APP_DIR/bot-engine/venv/bin/pip" install --upgrade pip -q
"$APP_DIR/bot-engine/venv/bin/pip" install flask requests python-dotenv gunicorn -q
# SQLite3 ya viene nativo en Python, no requiere pip install

# Generar archivo de entorno (.env) para el motor del bot
echo -e "  ⏳ Generando archivo .env con credenciales..."
cat <<EOF > "$APP_DIR/bot-engine/.env"
WHATSAPP_BUSINESS_API_TOKEN=$WHATSAPP_TOKEN
VERIFY_TOKEN=$VERIFY_TOKEN
PHONE_ID=$PHONE_ID
DEFAULT_TEST_NUMBER=$DEFAULT_TEST_NUMBER
NGROK_PUBLIC_URL=https://$API_DOMAIN
PORT=5001
EOF

# Ajustar permisos de seguridad (Apache debe poder leer/escribir la base de datos)
echo -e "  ⏳ Ajustando permisos de seguridad para el usuario $USER..."
chown -R $USER:$USER "$APP_DIR"
chown -R $USER:$USER "/var/www/$MAIN_DOMAIN"
chmod -R 775 "$APP_DIR/bot-engine/database" # Importante para que SQLite pueda escribir

# ==============================================================================
# FASE 6: CONFIGURACIÓN DE SERVICIOS SYSTEMD (Demonios de Gunicorn)
# ==============================================================================
echo -e "\n${GREEN}[6/8] Registrando servicios en Systemd para ejecución continua...${NC}"

# Servicio del Webhook Proxy
cat <<EOF > /etc/systemd/system/bot-webhook-proxy.service
[Unit]
Description=Gunicorn Webhook Proxy for WhatsApp Bot (Port 5000)
After=network.target

[Service]
User=$USER
Group=$USER
WorkingDirectory=$APP_DIR/webhook-proxy
Environment="PATH=$APP_DIR/webhook-proxy/venv/bin"
ExecStart=$APP_DIR/webhook-proxy/venv/bin/gunicorn --workers 3 --bind 127.0.0.1:5000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Servicio del Motor Core
cat <<EOF > /etc/systemd/system/bot-engine-core.service
[Unit]
Description=Gunicorn Core Engine for WhatsApp Bot (Port 5001)
After=network.target

[Service]
User=$USER
Group=$USER
WorkingDirectory=$APP_DIR/bot-engine
Environment="PATH=$APP_DIR/bot-engine/venv/bin"
ExecStart=$APP_DIR/bot-engine/venv/bin/gunicorn --workers 3 --bind 127.0.0.1:5001 server:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable bot-webhook-proxy.service
systemctl enable bot-engine-core.service
systemctl restart bot-webhook-proxy.service
systemctl restart bot-engine-core.service
echo -e "  ✅ Servicios Systemd habilitados e iniciados."

# ==============================================================================
# FASE 7: CONFIGURACIÓN DE APACHE Y PROXY INVERSO
# ==============================================================================
echo -e "\n${GREEN}[7/8] Configurando Servidor Web Apache y Proxy...${NC}"

# VirtualHost Frontend
cat <<EOF > /etc/apache2/sites-available/$MAIN_DOMAIN.conf
<VirtualHost *:80>
    ServerName $MAIN_DOMAIN
    ServerAlias www.$MAIN_DOMAIN
    DocumentRoot $WEB_ROOT

    <Directory $WEB_ROOT>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/${MAIN_DOMAIN}_error.log
    CustomLog \${APACHE_LOG_DIR}/${MAIN_DOMAIN}_access.log combined
</VirtualHost>
EOF

# VirtualHost API / Proxy Inverso
cat <<EOF > /etc/apache2/sites-available/$API_DOMAIN.conf
<VirtualHost *:80>
    ServerName $API_DOMAIN

    ProxyRequests Off
    ProxyPreserveHost On

    # Redirigir tráfico del Webhook al puerto 5000
    ProxyPass /webhook http://127.0.0.1:5000/webhook
    ProxyPassReverse /webhook http://127.0.0.1:5000/webhook

    # Redirigir tráfico del Dashboard Frontend a la API interna
    ProxyPass /dashboard http://127.0.0.1:5000/dashboard
    ProxyPassReverse /dashboard http://127.0.0.1:5000/dashboard

    ErrorLog \${APACHE_LOG_DIR}/${API_DOMAIN}_error.log
    CustomLog \${APACHE_LOG_DIR}/${API_DOMAIN}_access.log combined
</VirtualHost>
EOF

a2ensite "$MAIN_DOMAIN.conf" >/dev/null 2>&1
a2ensite "$API_DOMAIN.conf" >/dev/null 2>&1
systemctl restart apache2
echo -e "  ✅ Apache configurado y reiniciado."

# ==============================================================================
# FASE 8: SEGURIDAD SSL (CERTBOT)
# ==============================================================================
echo -e "\n${GREEN}[8/8] Configuración de SSL / HTTPS${NC}"
echo -e "${YELLOW}Para que Meta apruebe el Webhook, DEBES tener HTTPS (SSL).${NC}"
echo -e "${YELLOW}Asegúrate de que los dominios ($MAIN_DOMAIN y $API_DOMAIN) ya apunten a la IP de este servidor en tu proveedor de DNS.${NC}"

read -p "👉 ¿Deseas generar los certificados SSL de Let's Encrypt ahora? (s/N): " generate_ssl

if [[ "$generate_ssl" =~ ^[sS]$ ]]; then
    read -p "👉 Ingresa un correo electrónico para alertas de Let's Encrypt: " SSL_EMAIL
    echo -e "  ⏳ Solicitando certificado para $MAIN_DOMAIN..."
    certbot --apache -d "$MAIN_DOMAIN" -d "www.$MAIN_DOMAIN" --non-interactive --agree-tos -m "$SSL_EMAIL" --redirect
    echo -e "  ⏳ Solicitando certificado para $API_DOMAIN..."
    certbot --apache -d "$API_DOMAIN" --non-interactive --agree-tos -m "$SSL_EMAIL" --redirect
    echo -e "  ✅ Certificados instalados correctamente."
else
    echo -e "  ⚠️ Omitiendo SSL. Deberás configurarlo manualmente después con:"
    echo -e "     sudo certbot --apache -d $MAIN_DOMAIN"
    echo -e "     sudo certbot --apache -d $API_DOMAIN"
fi

# ==============================================================================
# FINALIZACIÓN
# ==============================================================================
echo -e "\n${CYAN}======================================================================${NC}"
echo -e "${CYAN}✨ ¡SISTEMA INSTALADO Y CONFIGURADO CON ÉXITO! ✨${NC}"
echo -e "${CYAN}======================================================================${NC}"
echo -e "📍 ${GREEN}Dashboard UI:${NC}    http://$MAIN_DOMAIN/dashboard/"
echo -e "📍 ${GREEN}URL Meta Webhook:${NC} http://$API_DOMAIN/webhook (o https:// si activaste SSL)"
echo -e "🔑 ${GREEN}Verify Token:${NC}     $VERIFY_TOKEN"
echo -e "======================================================================"
echo -e "${YELLOW}Siguientes pasos recomendados:${NC}"
echo -e "1. Entra a developers.facebook.com"
echo -e "2. Configura el Webhook usando la URL y el Verify Token de arriba."
echo -e "3. Suscribe el webhook a 'messages'."
echo -e "4. ¡Entra a tu Dashboard y comienza a chatear!"
echo -e "======================================================================\n"