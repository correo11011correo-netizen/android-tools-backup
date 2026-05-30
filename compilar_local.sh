#!/bin/bash

# ==============================================================================
# 🚀 SUPER COMPILADOR Y GUARDIÁN DE CALIDAD - STOCKPRO NATIVO
# ==============================================================================
# Este script consolida la validación de calidad y la compilación local.
# Soporta modo de chequeo rápido y compilación completa de APK.
# ==============================================================================

LOG_FILE="compilacion_local.log"
# Configuración de Entorno
export ANDROID_HOME=${ANDROID_HOME:-"$HOME/Android/Sdk"}
export PATH=$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/tools:$ANDROID_HOME/tools/bin

echo "🚀 Iniciando StockPro Super-Build... (Logs en $LOG_FILE)" | tee $LOG_FILE

# Manejo de argumentos
CHECK_ONLY=false
GRADLE_ONLY=false
DEV_MODE=false

if [[ "$1" == "--check" ]]; then
    CHECK_ONLY=true
    echo -e "
\033[1;30m💡 Modo 'Solo Chequeo' activado. Se omitirá la compilación final del APK.\033[0m" | tee -a $LOG_FILE
elif [[ "$1" == "--gradle" ]]; then
    GRADLE_ONLY=true
    echo -e "
\033[1;34m⚡ Modo 'Solo Gradle' activado. Saltando validaciones y prebuild.\033[0m" | tee -a $LOG_FILE
elif [[ "$1" == "--dev" ]]; then
    DEV_MODE=true
    echo -e "
\033[1;32m🛠️ Modo 'Dev' activado. Compilación rápida de Debug.\033[0m" | tee -a $LOG_FILE
fi

# Función para logs con marca de tiempo
log_with_time() {
    local msg="$1"
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') $msg" | tee -a $LOG_FILE
}

# Función para imprimir errores y salir
error_exit() {
    log_with_time "\033[0;31m❌ ERROR: $1\033[0m"
    echo "Revisa el archivo $LOG_FILE para más detalles."
    exit 1
}

# --- SISTEMA DE DIAGNÓSTICO DE BLOQUEOS ---
start_watchdog() {
    log_with_time "🛡️ Iniciando Watchdog Monitor..."
    (
        while true; do
            echo "--- Snapshot $(date '+%Y-%m-%d %H:%M:%S') ---" >> diagnostico_sistema.log
            ps aux | grep -E 'gradle|java' | grep -v grep >> diagnostico_sistema.log
            echo "Memory usage:" >> diagnostico_sistema.log
            free -m >> diagnostico_sistema.log
            echo "-------------------------------------------" >> diagnostico_sistema.log
            # LATIDO para evitar timeout del sistema
            echo "⏳ Gradle sigue trabajando... Manteniendo la conexión activa."
            sleep 60
        done
    ) &
    WATCHDOG_PID=$!
    log_with_time "🛡️ Monitor de supervivencia activo (PID: $WATCHDOG_PID). Registrando en diagnostico_sistema.log"
}

stop_watchdog() {
    if [ -n "$WATCHDOG_PID" ]; then
        kill $WATCHDOG_PID 2>/dev/null
        log_with_time "🛡️ Monitor de supervivencia detenido."
    fi
}

# Asegurar limpieza al salir
trap stop_watchdog EXIT

if [ "$GRADLE_ONLY" = false ]; then
    log_with_time "
--- 🔍 FASE 1: DIAGNÓSTICO DE HERRAMIENTAS ---"

    # 1. Verificar Node.js
    node -v 2>&1 | tee -a $LOG_FILE || error_exit "Node.js no está instalado."
    log_with_time "✅ Node.js detectado"

    # 2. Verificar Java (JDK 17)
    java -version 2>&1 | grep "version" | tee -a $LOG_FILE || error_exit "Java JDK no instalado."
    log_with_time "✅ Java JDK detectado"

    # 3. Verificar Android SDK / ADB
    adb version 2>&1 | tee -a $LOG_FILE || error_exit "Android SDK no encontrado en el PATH."
    log_with_time "✅ ADB detectado"

    # 4. Verificar Variables de Entorno
    if [ -z "$ANDROID_HOME" ]; then
        error_exit "ANDROID_HOME no está configurado."
    fi
    log_with_time "✅ Variables de entorno básicas verificadas"

    if [ "$DEV_MODE" = false ]; then
        log_with_time "
--- 🛡️  FASE 2: PUERTA de CALIDAD (QUALITY GATE) ---"

        log_with_time "Ejecutando ESLint..."
        npx eslint . --max-warnings 100 2>&1 | tee -a $LOG_FILE
        if [ $? -ne 0 ]; then
            log_with_time "⚠️  Advertencia: Se encontraron errores de Linting."
        fi

        log_with_time "Analizando sintaxis JS..."
        find . -name "*.js" -not -path "*/node_modules/*" -not -path "*/.expo/*" -exec node --check {} \; 2>&1 | tee -a $LOG_FILE
        if [ $? -ne 0 ]; then
            error_exit "Error de sintaxis detectado en los archivos JS."
        fi

        log_with_time "Ejecutando tests unitarios (Jest)..."
        npx jest --passWithNoTests 2>&1 | tee -a $LOG_FILE
        if [ $? -ne 0 ]; then
            error_exit "Se detectaron errores en los tests unitarios."
        fi

        log_with_time "Verificando compatibilidad de dependencias..."
        npx expo install --check 2>&1 | tee -a $LOG_FILE

        log_with_time "Validando Bundle JS (Metro)..."
        npx expo export --platform android 2>&1 | tee -a $LOG_FILE
        if [ $? -ne 0 ]; then
            error_exit "Error en el empaquetado de JS (Metro)."
        fi
        log_with_time "✅ Puerta de calidad superada."
    fi

    log_with_time "
--- 🩺 FASE 3: EXPO DOCTOR ---"
    npx expo-doctor 2>&1 | tee -a $LOG_FILE || log_with_time "⚠️  Expo Doctor encontró algunos avisos."

    log_with_time "
--- 📦 FASE 4: SINCRONIZACIÓN de DEPENDENCIAS ---"
    npm install 2>&1 | tee -a $LOG_FILE || error_exit "Error al instalar dependencias npm."
    log_with_time "✅ Dependencias instaladas"

    log_with_time "
--- 🛠️ FASE 5: PREBUILD (Sincronización Nativa) ---"
    npx expo prebuild --platform android 2>&1 | tee -a $LOG_FILE || error_exit "Error en expo prebuild."
    log_with_time "✅ Carpeta /android sincronizada"
    fi

    if [ "$CHECK_ONLY" = true ]; then
        log_with_time "
    \033[1;32m========================================================\033[0m"
        log_with_time "\033[1;32m✅ VERIFICACIÓN COMPLETADA: EL PROYECTO ESTÁ SANO\033[0m"
        log_with_time "\033[1;32m========================================================\033[0m"
        exit 0
    fi

# --- FUNCIÓN DE VERIFICACIÓN DE SALUD ---
verify_gradle_health() {
    log_with_time "🩺 Verificando salud de la configuración Gradle..."
    if ! grep -q "hermesEnabled" android/gradle.properties; then
        log_with_time "⚠️  Propiedad 'hermesEnabled' ausente. Aplicando corrección automática..."
        echo "hermesEnabled=true" >> android/gradle.properties
        log_with_time "✅ 'hermesEnabled=true' agregado a gradle.properties"
    fi
    local health_check=$(./gradlew help 2>&1)
    if [[ $? -ne 0 ]]; then
        log_with_time "\033[0;31m❌ Error de Evaluación de Gradle detectado\033[0m"
        local error_msg=$(echo "$health_check" | sed -n '/What went wrong:/,$p')
        log_with_time "Detalle del problema:
$error_msg"
        error_exit "El proyecto Gradle no puede ser evaluado."
    fi
    log_with_time "✅ Configuración de Gradle saludable."
}

log_with_time "
--- 🏗️ FASE 6: COMPILACIÓN DEL APK (Gradle) ---"

log_with_time "🧹 Liberando memoria: Deteniendo Daemons de Gradle..."
cd android && ./gradlew --stop >> $LOG_FILE 2>&1
cd ..

verify_gradle_health
start_watchdog

cd android >> $LOG_FILE 2>&1 || error_exit "No se pudo acceder a la carpeta /android."

GRADLE_TASK="assembleRelease"
if [ "$DEV_MODE" = true ]; then
    GRADLE_TASK="assembleDebug"
fi

log_with_time "Iniciando limpieza de Gradle (gradlew clean --info --no-daemon)..."
./gradlew clean --info --no-daemon 2>&1 | tee -a $LOG_FILE || error_exit "Error ejecutando gradlew clean."
log_with_time "✅ Limpieza de Gradle completada."

log_with_time "Iniciando compilación de APK: $GRADLE_TASK (--info --no-daemon)..."
./gradlew $GRADLE_TASK --info --no-daemon 2>&1 | tee -a $LOG_FILE || error_exit "Error durante la compilación de Gradle."
log_with_time "✅ Proceso de Gradle finalizado."

stop_watchdog

log_with_time "
\033[1;32m✅ COMPILACIÓN COMPLETADA CON ÉXITO\033[0m"
echo "--------------------------------------------------------------------------------" | tee -a $LOG_FILE
if [ "$DEV_MODE" = true ]; then
    echo "📍 Tu APK de DEBUG se encuentra en: android/app/build/outputs/apk/debug/app-debug.apk" | tee -a $LOG_FILE
else
    echo "📍 Tu APK de RELEASE se encuentra en: android/app/build/outputs/apk/release/app-release.apk" | tee -a $LOG_FILE
fi
echo "--------------------------------------------------------------------------------" | tee -a $LOG_FILE
