# Campañas push con Firebase Cloud Messaging (sin backend)

Todo se gestiona desde la consola de Firebase: **Interactuar → Messaging**.
La app ya está preparada para recibir y mostrar las campañas.

## Qué hace la app

| Estado de la app | Quién muestra la notificación |
|---|---|
| Cerrada o en segundo plano | El SDK de FCM (Android/iOS), con el ícono de campana y el color cuero. |
| Abierta (primer plano) | Android: aviso dentro de la app con el título, el texto y un botón **Ver** si la campaña indica a dónde ir. iOS: notificación del sistema. |

- Cada usuario queda suscrito al tema **`avisos`** la primera vez que inicia sesión
  (y a `pedidos`). Puede desactivarlo en **Perfil → Notificaciones**.
- Al tocar la notificación, la app abre la pantalla indicada en los datos
  personalizados (ver abajo).

## Crear la campaña

1. Consola de Firebase → proyecto **ganaderiapp-d10e5** → **Messaging** →
   **Crear tu primera campaña** (o **Nueva campaña**) → **Mensajes de Firebase Notifications**.
2. **Notificación**
   - *Título* y *Texto* de la notificación.
   - *Imagen de la notificación* (opcional): URL pública **https** de una imagen
     JPG/PNG de menos de 1 MB, idealmente 2:1 (por ejemplo 1024×512).
   - *Nombre de la notificación*: solo para identificarla en la consola.
3. **Enviar mensaje de prueba** (recomendado antes de lanzarla):
   ejecuta la app en el celular, busca en la consola de depuración la línea
   `FCM token: ...`, copia el token y agrégalo en la consola de Firebase.
4. **Destino**, elige una opción:
   - **Tema** → `avisos`. *Recomendado:* respeta a quien desactivó los avisos.
   - **Segmento de usuarios** → app `com.example.proyecto_final`: llega a todos
     los dispositivos con la app instalada, aunque hayan desactivado los avisos.
5. **Programación**: *Ahora*, o una fecha y hora. También se puede
   repetir (diaria, semanal…) o enviar en la zona horaria de cada usuario.
6. **Opciones adicionales** (opcional):
   - *Datos personalizados*: definen qué abre la notificación al tocarla.
   - *Vencimiento*: cuánto tiempo intenta FCM entregarla a teléfonos apagados.
7. **Revisar → Publicar**.

### Datos personalizados que entiende la app

| Clave | Valores | Abre |
|---|---|---|
| `tab` | `razas`, `insumos`, `inventario` | Esa pestaña del inicio |
| `route` | `/orders` | Mis pedidos |
| | `/cart` | Carrito |
| | `/profile` | Perfil |
| | `/notifications` | Ajustes de notificaciones |
| | `/map` | Ubicación de la tienda |

Ejemplo: promoción de vacunas → clave `tab`, valor `insumos`.
Sin datos personalizados, la notificación solo abre la app.

## Seguimiento

En **Messaging** se ven las campañas enviadas, programadas y en borrador, con
cuántos mensajes se enviaron. Desde ahí se puede duplicar, editar o detener una
campaña programada.

> Las estadísticas de **aperturas** y los segmentos por audiencia/propiedades de
> usuario requieren Google Analytics (`firebase_analytics`), que esta app no
> incluye. El envío funciona igual sin él.

## Problemas comunes

- **No llega nada**: en Android 13+ el usuario debe aceptar el permiso de
  notificaciones (la app lo pide al iniciar sesión). Revisa también que la app
  no tenga las notificaciones bloqueadas en los ajustes del teléfono.
- **Llega sin aparecer arriba de la pantalla**: Android usa el canal por
  defecto de FCM ("Otros"/"Miscellaneous"), de importancia normal. El usuario
  puede subirle la importancia en Ajustes → Apps → GanaderiApp → Notificaciones.
- **Tema `avisos` sin destinatarios**: la consola puede tardar hasta 24 h en
  reconocer un tema nuevo; mientras tanto usa *Segmento de usuarios* o un mensaje de prueba.
- **Llega con retraso**: el modo de ahorro de batería o "Doze" de Android puede
  retrasar la entrega; prueba con el teléfono desbloqueado y con conexión.
