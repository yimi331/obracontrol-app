# ObraControl – App móvil (Flutter)

App para **clientes** y **trabajadores / líderes de obra**. Usa la API de Laravel
(`/api/v1`) y las mismas cuentas de la página web. Las empresas y el super admin
trabajan desde la web (en la app ven un aviso).

## Qué hace

| Cliente | Trabajador / líder |
|---|---|
| Ver sus obras: avance, cronograma, fotos de cada avance, materiales y equipo | Ver sus actividades (por hacer y completadas) |
| Reportar novedades y aprobar/rechazar días extra | Registrar avances con fotos (cámara o galería) |
| Crear solicitudes con fotos y enviarlas a empresas verificadas | Reportar novedades (clima, material, accidente…) |
| Revisar cotizaciones ítem por ítem, aceptarlas o rechazarlas | Líder: completar actividades y terminar la obra |
| Recibir la obra y calificar a la empresa | Avisos de actividades y novedades |
| Avisos, perfil, cambiar contraseña, registro de cuenta | Perfil y cambiar contraseña |

## Funciones que solo tiene la app

| Función | Quién | Dónde |
|---|---|---|
| **Cómo llegar a la obra** (abre Google Maps con la dirección) | Todos | Detalle de la obra |
| **Llamar con un toque** a la empresa (cliente/trabajador) o al cliente (líder) | Todos | Detalle de la obra |
| **WhatsApp** con un mensaje ya escrito sobre la obra | Todos | Detalle de la obra |
| **Compartir el avance** (porcentaje, estado, entrega) por WhatsApp, correo… | Todos | Detalle de la obra |
| **Calculadora de materiales**: pintura, pisos/enchape y drywall, sin internet | Todos | Botón 🧮 arriba |
| **Lista de seguridad del día** (casco, botas, arnés…) antes de empezar | Trabajador / líder | Inicio |
| **Foto directa con la cámara** al registrar avances | Trabajador / líder | Registrar avance |

## Requisitos

- Flutter (instalado en `C:\Users\sotoy\flutter`). Para usar `flutter` en cualquier
  terminal, agregue `C:\Users\sotoy\flutter\bin` al PATH de Windows.
- Para el celular: **Android Studio** (trae el Android SDK). Después de instalarlo:
  `flutter doctor --android-licenses`.
- El servidor Laravel encendido: `php artisan serve --host=0.0.0.0 --port=8000`.

## Forma rápida (recomendada): app ya compilada

En VS Code elija **★ App como celular (Laravel + ventana de celular)** y presione F5.
Abre la app en una ventana de Edge con tamaño de celular (412 × 915) para usarla con el
mouse, y carga en ~1 segundo. Solo se recompila
(~1 minuto) cuando cambió algo en `lib/`; si no, arranca de una.
A mano: `powershell -ExecutionPolicy Bypass -File app_movil/compilar_web.ps1`
(con `-Forzar` recompila siempre).

Desde el navegador del celular (mismo Wi-Fi) también funciona: `http://192.168.1.75:8000/app/`.

## Modo desarrollo (lento: ~35 s compilando + ~10 s cargando, pero con recarga en caliente)

```
cd app_movil
flutter run -d edge
```

Usa `http://localhost:8000/api/v1`.

## Probar en un celular Android real

1. PC y celular en la **misma red Wi-Fi**.
2. En el PC, la IP: `ipconfig` → *Dirección IPv4* (ej. `192.168.1.75`).
3. Permitir el puerto 8000 en el firewall (PowerShell **como administrador**, una vez):
   ```
   New-NetFirewallRule -DisplayName "ObraControl Laravel 8000" -Direction Inbound -Protocol TCP -LocalPort 8000 -Action Allow -Profile Private
   ```
4. Celular con *Depuración USB* activada, conectado por cable:
   ```
   flutter run --dart-define=API_URL=http://192.168.1.75:8000/api/v1
   ```
   O generar el instalador: `flutter build apk --dart-define=API_URL=http://192.168.1.75:8000/api/v1`
   (queda en `build/app/outputs/flutter-apk/app-release.apk`).

La dirección del servidor también se puede cambiar dentro de la app: botón **⚙** en la
pantalla de inicio de sesión (tiene un botón **Probar** para ver si responde).

## Emulador de Android

Usa `http://10.0.2.2:8000/api/v1` por defecto (10.0.2.2 es el PC visto desde el emulador).

## Estructura

```
lib/
  main.dart            arranque y "puerta" según la sesión y el rol
  config.dart          dirección del servidor
  sesion.dart          token guardado en el teléfono y datos del usuario
  api/api.dart         peticiones a Laravel (token, errores en español, fotos)
  tema.dart            colores de ObraControl
  pantallas/acceso/    login, registro, servidor, contraseña, política de datos
  pantallas/cliente/   obras, solicitudes, cotizaciones, empresas
  pantallas/trabajador/ actividades
  pantallas/comun/     detalle de obra, avances, novedades, avisos, perfil
  widgets/             componentes compartidos
```

## Pruebas

```
flutter analyze
flutter test
```
