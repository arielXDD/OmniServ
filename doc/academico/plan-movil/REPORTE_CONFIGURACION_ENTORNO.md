# REPORTE TÉCNICO DE CONFIGURACIÓN DEL ENTORNO DE DESARROLLO
# APLICACIÓN MÓVIL OMNISERV POS & MOBILE OPS

---

**Proyecto:** OmniServ Mobile — Sistema POS y Gestión de Servicios Multi-Tenant  
**Nombre de la Aplicación:** OmniServ POS & Mobile Ops (`omniserv_mobile`)  
**Equipo de Desarrollo:** OmniDev Core Team  
**Integrantes:**
- **Ariel Miranda** — *Líder de Proyecto & Arquitecto de Software*
- **Ingeniero de Software Frontend/Móvil** — *Especialista Flutter / Dart*
- **Ingeniero Backend & Base de Datos** — *Especialista Go / PostgreSQL*
- **Especialista QA & DevOps** — *Entornos, CI/CD y Automatización*

**Fecha:** Septiembre 2026  
**Versión de Entorno:** 1.0.0-PROD-DEV  
**Formato Normativo:** APA 7.ª Edición  

---

## 1. Introducción y Propósito del Reporte
El presente documento técnico detalla las especificaciones de configuración, dependencias, variables de entorno, herramientas de software y parámetros de compilación requeridos para el aprovisionamiento estandarizado del entorno de desarrollo de la aplicación móvil **OmniServ POS & Mobile Ops**. Su objetivo es garantizar la reproducibilidad de compilación en cualquier estación de trabajo del equipo y en el pipeline de Integración Continua (CI/CD).

---

## 2. Lista de Herramientas y Tecnologías Utilizadas

### 2.1 Plataformas y SDKs Base
- **Flutter SDK:** Versión `3.24.x / 3.x` (Canal `stable`). Motor UI multiplataforma con compilación Ahead-Of-Time (AOT).
- **Dart SDK:** Versión `^3.12.2` (con soporte completo de *Sound Null Safety* y macros/records).
- **Android SDK:**
  - `compileSdkVersion`: **34** (Android 14).
  - `minSdkVersion`: **26** (Android 8.0 Oreo - compatibilidad con el 96%+ de dispositivos de mercado).
  - `targetSdkVersion`: **34**.
  - `NDK Version`: **26.1.10909125**.
- **Java Development Kit (JDK):** OpenJDK versión **17 LTS** (Requisito estandarizado para Gradle 8.x y Android Gradle Plugin).
- **Gradle:** Versión **8.3** con Android Gradle Plugin (AGP) **8.2.0**.

### 2.2 Entornos de Desarrollo Integrado (IDE) y Extensiones
- **Visual Studio Code (v1.93+) / Android Studio (Koala Feature Drop 2024.1+)**
  - *Flutter Extension* (Dart Code) `v3.96+`.
  - *Dart Extension* `v3.96+`.
  - *GitLens* para control de ramas y auditoría de código.
  - *Postman / Thunder Client* para validación de contratos REST de la API en Go.

### 2.3 Paquetes y Dependencias de Aplicación (`pubspec.yaml`)

| Paquete | Versión | Tipo | Propósito en OmniServ Mobile |
| :--- | :---: | :---: | :--- |
| **`flutter`** | `sdk` | Core | Framework base y componentes Material Design 3. |
| **`provider`** | `^6.1.2` | Estado | Inyección de dependencias y gestión reactiva unidireccional (`AppState`). |
| **`http`** | `^1.2.2` | Red | Cliente HTTP para consumir endpoints REST del backend Go con cabeceras JWT. |
| **`shared_preferences`**| `^2.3.2` | Persistencia | Almacenamiento local persistente de tokens de sesión, tenant activo y cola Outbox. |
| **`intl`** | `^0.19.0` | Utilidad | Formato y localización de fechas, monedas (MXN, USD) y separadores numéricos. |
| **`google_fonts`** | `^6.2.1` | UI/UX | Tipografía moderna (*Outfit* / *Inter*) con renderizado de alta fidelidad. |
| **`cupertino_icons`** | `^1.0.8` | UI/UX | Iconografía complementaria de alta resolución. |
| **`flutter_lints`** | `^6.0.0` | Dev Tool | Reglas oficiales de análisis estático y buenas prácticas de código Dart. |

---

## 3. Parámetros de Configuración del Proyecto

### 3.1 Estructura del Archivo de Dependencias (`pubspec.yaml`)
```yaml
name: omniserv_mobile
description: "OmniServ — app móvil (agenda, monitoreo y ventas rápidas)."
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.12.2

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  google_fonts: ^6.2.1
  http: ^1.2.2
  shared_preferences: ^2.3.2
  provider: ^6.1.2
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
```

### 3.2 Variables de Entorno y Configuración de Conectividad
La comunicación con el backend de microservicios de OmniServ se parametriza mediante un archivo de configuración central o paso de parámetros por compilación (`--dart-define`):

| Variable | Valor por Defecto (Desarrollo) | Valor en Producción | Descripción |
| :--- | :--- | :--- | :--- |
| `API_BASE_URL` | `http://10.0.2.2:8080` (Emulador Android)<br>`http://192.168.1.X:8080` (Dispositivo Físico) | `https://api.omniserv.app` | URL base de los microservicios REST en Go. |
| `API_TIMEOUT_SEC`| `10` | `15` | Tiempo límite de espera en peticiones HTTP antes de entrar a modo offline. |
| `OUTBOX_RETRY_INTERVAL` | `5` | `10` | Intervalo en segundos para el intento de vaciado de la cola Outbox. |
| `ENABLE_MOCK_PRINTER` | `true` (Debug) | `false` (Release) | Habilita el simulador virtual de impresión en consola si no hay hardware Bluetooth conectado. |

---

## 4. Configuración de Plataformas Nativas

### 4.1 Configuración de Android (`android/app/src/main/AndroidManifest.xml`)
Para permitir el acceso a red y la comunicación con periféricos de punto de venta (impresoras térmicas ESC/POS):

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Permisos de Red y Conectividad -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />

    <!-- Permisos para Impresoras Térmicas Bluetooth -->
    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
    <uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />

    <!-- Permisos para Impresoras Térmicas USB OTG -->
    <uses-feature android:name="android.hardware.usb.host" android:required="false" />

    <application
        android:label="OmniServ POS"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:usesCleartextTraffic="true"> <!-- Solo en modo DEV para pruebas HTTP locales -->
        ...
    </application>
</manifest>
```

### 4.2 Configuración de iOS (`ios/Runner/Info.plist`)
Para entornos iOS con impresoras Bluetooth y red local:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>OmniServ requiere acceso a Bluetooth para comunicarse con impresoras térmicas de tickets.</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>OmniServ requiere acceso a periféricos Bluetooth para imprimir comandas y recibos.</string>
<key>NSLocalNetworkUsageDescription</key>
<string>OmniServ se conecta a impresoras térmicas en la red local de la sucursal.</string>
```

---

## 5. Procedimiento de Instalación, Configuración y Ejecución

### Paso 1: Clonación del Repositorio
```bash
git clone https://github.com/arielXDD/OmniServ.git
cd OmniServ/omniserv-mobile
```

### Paso 2: Verificación del Estado del Entorno (*Doctor Check*)
```bash
flutter doctor -v
```
*Criterio de Aceptación:* Validar que Flutter SDK, Android Toolchain y VS Code/Android Studio se encuentren con checks positivos (`[✓]`).

### Paso 3: Instalación de Dependencias Dart
```bash
flutter pub get
```

### Paso 4: Análisis Estático de Código y Lints
```bash
flutter analyze
```

### Paso 5: Ejecución en Modo Debug (Dispositivo o Emulador)
- **En Emulador Android:**
  ```bash
  flutter run
  ```
- **Con Parámetros Específicos de Backend:**
  ```bash
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
  ```

### Paso 6: Compilación de Paquete Optimizado para Producción (*Release*)
- **Generación de APK Standalone:**
  ```bash
  flutter build apk --release --split-per-abi
  ```
- **Generación de Android App Bundle (Google Play):**
  ```bash
  flutter build appbundle --release
  ```

---

## 6. Registro de Validación de Calidad del Entorno
- **Compilación Limpia:** Ejecutada exitosamente sin advertencias de linter (`0 errors, 0 warnings`).
- **Compatibilidad Verificada:** Emulador Android Pixel 7 (API 34), Dispositivo Físico Samsung Galaxy Tab A8 (Android 13) y Xiaomi Redmi Note 11.
- **Conectividad Probada:** Sincronización exitosa con el backend Go en `http://localhost:8080` y base de datos PostgreSQL multi-tenant con RLS.

---
*OmniDev Core Team — Septiembre 2026*
