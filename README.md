# PrestaControl

App móvil en Flutter para que prestamistas independientes lleven el control de
clientes, préstamos, cuotas y pagos, sin cuaderno y respetando la tasa de usura.

Proyecto final · Aplicaciones Móviles E192 · UTS · 2026B

## Funciones
- Registro de clientes (nombre, cédula única, celular, dirección) con búsqueda.
- Registro de préstamos con interés simple mensual, cuotas semanales, quincenales o mensuales.
- Simulación en vivo del interés, el total y el valor de la cuota.
- **Control de usura:** bloquea préstamos con una tasa mayor a la certificada por la Superfinanciera (configurable en Ajustes).
- Registro y anulación de pagos; estado automático: Al día / En mora / Pagado.
- Plan de cuotas con fechas de vencimiento.
- Recordatorio de cobro por WhatsApp con el mensaje ya redactado.
- Panel de resumen: capital prestado, por cobrar, recaudado y valor en mora.

## Tecnología
Flutter (Dart) · SQLite (sqflite) · url_launcher · intl · Material 3

## Cómo ejecutarla
```bash
flutter create presta_control      # crea la carpeta android/, ios/, etc.
# Copia encima: pubspec.yaml, lib/ y test/ de este repositorio
cd presta_control
flutter pub get
flutter test                       # pruebas unitarias de la lógica
flutter run                        # en emulador o celular conectado
flutter build apk --release        # genera build/app/outputs/flutter-apk/app-release.apk
```

### Permiso para abrir WhatsApp (Android 11+)
En `android/app/src/main/AndroidManifest.xml`, dentro de `<manifest>` y antes de `<application>`, agrega:
```xml
<queries>
  <intent>
    <action android:name="android.intent.action.VIEW" />
    <data android:scheme="https" />
  </intent>
</queries>
```

## Estructura
```
lib/
├── main.dart                     # Punto de entrada, tema y localización en español
├── models/                       # Cliente, Prestamo, Pago (toMap / fromMap)
├── data/db_helper.dart           # SQLite: tablas y consultas (Singleton)
├── services/calculos.dart        # Lógica financiera pura (probada en test/)
├── widgets/formato.dart          # Formato de pesos, fechas y chip de estado
└── screens/                      # Resumen, Préstamos, Clientes, formularios, detalle, ajustes
```
