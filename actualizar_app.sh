#!/bin/bash
# --- CONFIGURACIÓN ---
VERSION_CODE_NUEVO=23
VERSION_NOMBRE_NUEVO="1.0.1"
# ---------------------

cat <<INNER > app.json
{
  "expo": {
    "name": "StockPro",
    "slug": "stockpro-oficial",
    "version": "$VERSION_NOMBRE_NUEVO",
    "android": {
      "package": "com.stockpro.gestion.app",
      "versionCode": $VERSION_CODE_NUEVO
    },
    "plugins": [
      ["expo-build-properties", { "android": { "compileSdkVersion": 36, "targetSdkVersion": 35 } }]
    ],
    "extra": { "eas": {} }
  }
}
INNER

export EXPO_TOKEN='VIv7c7cGNrA00badz3mBssG_IsKBgGQIE2DByBT4'
npx eas-cli build -p android --profile production --non-interactive
