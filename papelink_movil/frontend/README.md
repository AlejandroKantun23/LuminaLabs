# Papelink — Aplicación Móvil (Cliente)

Aplicación móvil desarrollada en **Flutter** para clientes de papelerías minoristas. Permite consultar el catálogo de artículos con disponibilidad en tiempo real, filtrar por categorías, gestionar un carrito persistente y apartar pedidos para recoger y pagar directamente en mostrador sin hacer fila.

El sistema se conecta mediante una **API REST (Node.js + Express)** a una base de datos **MySQL** compartida con el Punto de Venta Web (**Papelink POS**), sincronizando inventarios y estados de pedido en tiempo real.

## Estructura del Proyecto
```T
papelink_movil/
└── frontend/
    ├── android/                     # Configuración nativa Android (permisos de red y HTTP local)
    └── lib/
        ├── main.dart                # Punto de entrada e inicialización del carrito local
        ├── config/
        │   └── api_config.dart      # URL base dinámica (API_URL) y tiempo de espera (45s)
        ├── models/
        │   ├── usuario.dart         # Modelo de usuario y serialización JSON
        │   ├── producto.dart        # Modelo de producto, categorías e indicadores de stock
        │   └── pedido.dart          # Modelo de pedido, partidas y estados de seguimiento
        ├── screens/
        │   ├── splash_screen.dart   # Pantalla de carga y validación de sesión activa
        │   ├── login_screen.dart    # Inicio de sesión con validación de formulario
        │   ├── register_screen.dart # Registro de nuevos clientes
        │   ├── main_shell_screen.dart # Contenedor principal con navegación inferior (5 pestañas)
        │   ├── home_screen.dart     # Catálogo en vivo, buscador y filtro por categorías
        │   ├── cart_screen.dart     # Carrito de compras, cálculo de IVA y creación de apartado
        │   ├── pedidos_screen.dart  # Pedidos activos e historial con sincronización automática
        │   ├── profile_screen.dart  # Consulta y edición de teléfono móvil del cliente
        │   ├── settings_screen.dart # Ajustes de cuenta y cierre de sesión
        │   ├── contactos_screen.dart # Información del equipo de desarrollo (LuminaLabs)
        │   ├── recoverypassword_screen.dart # Flujo de recuperación por código
        │   └── newpassword_screen.dart      # Restablecimiento de contraseña
        ├── services/
        │   ├── usuario_service.dart # Consumo de endpoints /auth (login, register, me)
        │   ├── producto_service.dart # Consulta de catálogo en tiempo real (/productos)
        │   ├── pedido_service.dart  # Creación, consulta y cancelación de apartados (/pedidos)
        │   ├── carrito_service.dart # Gestión reactiva y persistencia local del carrito por usuario
        │   ├── session_service.dart # Almacenamiento seguro del token JWT (FlutterSecureStorage)
        │   └── codigo_service.dart  # Generación y validación de códigos de verificación
        └── widgets/                 # Componentes reutilizables (tarjetas, barras de progreso, chips, modales)
```
## Requisitos Previos
Flutter SDK (>= 3.x) y Dart

Android Studio (con SDK de Android y emulador configurado) o dispositivo Android físico

Node.js (>= 18.x) y npm (para ejecutar el servidor papelink_web/Backend)

MySQL 8.0 (local vía Workbench/HeidiSQL o instancia remota en Railway)

## Configuración e Instalación

1. Clonar el repositorio e instalar dependencias

git clone <https://github.com/AlejandroKantun23/LuminaLabs.git>
cd papelink_movil/frontend
flutter pub get

## Modos de Ejecución
En Este Caso Tenemos 2 Modos

Versión A: Entorno de Desarrollo Local (Emulador + MySQL Local)
Utilizado durante el desarrollo diario para pruebas rápidas en computadora sin depender de internet externo.

1- Base de datos local Asegurandose primero de tener encendido el servidor MySQL local con el esquema papeleria importado este se puede encontrar en el apartado de papelink_web este tiene que ser copiado y ejecutado en mysql workbench:

Manejandose con un .env ubicado en el backend de papelink_web
PORT=3000
DB_HOST=localhost
DB_PORT=3307
DB_USER=<Usuario Mysql>
DB_PASSWORD=<contraseña Mysql>
DB_NAME=papeleria

JWT_secret=<Codigo generado por el comando adjuntado en la parte inferior>
JWT_expiration=8h <Las horas de una jornada laboral>

// comando para jwt: node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"

2- Encender el Backend: En papelink_web/Backend, verifica que tu archivo .env apunte a localhost:3307 y ejecuta:
npm install
npm run dev

3-Ejecutar la App en Emulador Android:
Por defecto, ApiConfig apunta a http://10.0.2.2:3000/api (puente hacia el localhost de la PC). Inicia el emulador y corre:
flutter run

Versión B: Entorno de Presentación / Exposición (Dispositivos Físicos + Nube Railway)
Utilizado para demostraciones en vivo con múltiples teléfonos Android físicos sincronizados con el POS Web mediante base de datos en la nube.

1-Base de datos en la nube (Railway): Configura el archivo .env de papelink_web/Backend con las credenciales de Railway (DB_HOST=gondola.proxy.rlwy.net, DB_NAME=railway,DB_PASSWORD=YhFDnrKJsqSMMwhLOMdtFroTZdaIqBsh) y arranca el servidor en la laptop anfitriona:
npm run dev

2- Obtener la IP local de la laptop: Conecta la laptop y los teléfonos Android a la misma red Wi-Fi o Hotspot móvil, abre una terminal y obtén la Dirección IPv4:
ipconfig

3- Compilar el APK con la IP del servidor: Genera el instalador inyectando la URL de la API en tiempo de compilación:

flutter build apk --release --dart-define=API_URL=http://<TU_IPV4>:3000/api
(Ejemplo: flutter build apk --release --dart-define=API_URL=http://10.xx.xxx.xx:3000/api )

4- Instalar en Android: Copia el archivo generado desde build/app/outputs/flutter-apk/app-release.apk al dispositivo móvil e instálalo (el tráfico HTTP local está habilitado mediante network_security_config.xml).

## Credenciales de Prueba
Para probar la aplicación inmediatamente tras levantar el entorno:
Correo Electronico: carlos@correo.com
contraseña 12345
Este siendo de Rol Cliente

## Equipo de Desarrollo — LuminaLabs
Jose Alejandro Kantun Mukul

Angel de Jesus Arizmendi Reyes

Luis Angel Peraza Cupul

Carlos Said Loria Gil