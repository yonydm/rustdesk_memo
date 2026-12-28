# MemosoftRemoto — Especificación de la API server

Qué envía el cliente MemosoftRemoto a un servidor web propio y qué respuesta espera.
Sacado del código fuente del fork `yonydm/rustdesk_memo` (RustDesk 1.5.3) y de la documentación pública citada al final.
Fecha: 30/11/2026.

---

## 1. Qué es y cómo se activa

MemosoftRemoto puede reportar a un servidor web propio, la **API server**, por HTTP + JSON. Con eso se obtiene:

- las PCs en línea y sus datos de hardware;
- el historial de conexiones y de archivos transferidos;
- el login de los técnicos con los usuarios de Memosoft;
- una libreta de direcciones compartida.

Hoy está desactivado.

Hay dos servidores distintos:

| Servidor | Estado | Función |
|---|---|---|
| **Conexiones** — `remoto.memosoft.ar` (hbbs/hbbr, puertos 21115–21117) | Ya existe | Empareja las dos PCs y retransmite la sesión. No guarda datos ni historial. |
| **API server** (HTTP) | A construir | Datos de equipos, auditoría, login y libreta. En RustDesk oficial lo provee el producto pago *RustDesk Server Pro*. |

```
PC con MemosoftRemoto ──(ID, sesión)────────────► remoto.memosoft.ar   (ya existe)
        │
        └──(sysinfo, heartbeat, auditoría)──────► API server            (a construir)
Técnico (variante Soporte) ──(login, libreta)───► API server
```

### Activación

Se activa por variante, con una línea en `res/memosoft/custom_client.py`, dentro de `override-settings`:

```python
"override-settings": {
    "api-server": "https://api.memosoft.ar",
}
```

No requiere cambios en el código Rust. El cliente decide la URL así (`get_api_server`, `src/common.rs`):

1. Si la opción `api-server` tiene valor, usa esa URL (sin la `/` final).
2. Si no, y hay un servidor de conexiones configurado a mano, usa `http://<ese host>:21114`.
3. Si no, usa `https://admin.rustdesk.com`. Como es un servidor público de RustDesk, el cliente lo detecta y **no envía nada**. Es el caso actual.

Detalles:
- Una URL `https://…:21114` pierde el puerto (queda en 443).
- La opción `no-register-device` apaga todo el mecanismo.

---

## 2. Convenciones generales

Todas las rutas cuelgan de la URL base (ej. `https://api.memosoft.ar/api/login`).

| Tema | Comportamiento del cliente |
|---|---|
| Transporte | HTTPS obligatorio: la contraseña del login viaja en texto plano dentro del JSON. |
| Método | `POST` para casi todo; `GET` para `login-options`, `/api/ab` (modo simple), `/api/users`, `/api/peers`, `/api/device-group/accessible`; `PUT`/`DELETE` en la libreta avanzada. |
| Cuerpo | JSON en UTF-8. El login desde la interfaz **no** manda `Content-Type: application/json` (llega como `text/plain`): parsear el cuerpo como JSON sin mirar la cabecera. |
| Autenticación | Después del login: `Authorization: Bearer <access_token>`. Las rutas de equipo (sysinfo, heartbeat, auditoría) **no** llevan token; el equipo se identifica por `id` + `uuid`. |
| Errores | HTTP 200 con `{"error": "mensaje"}`: el cliente muestra el mensaje tal cual. **401** en rutas con token: el cliente cierra la sesión local. Otros códigos se muestran como "HTTP <código>". |
| Tiempo de espera | 12 s por petición (Rust). |
| Paginación | Parámetros `current` (página, desde 1) y `pageSize` (el cliente usa 100). Respuesta `{"total": N, "data": [...]}`. El cliente pide páginas mientras `current * pageSize < total`. |

Identificación de cada PC:
- `id`: el ID de 9 dígitos que ve el usuario (string, ej. `"123456789"`). Puede cambiar si se reinstala.
- `uuid`: identificador único del equipo, en base64. Estable. Conviene usar el par `id` + `uuid` como clave.

---

## 3. Login y sesión (usuarios de Memosoft)

Las cuatro rutas pueden envolver el login que ya tiene la API de Memosoft. El cliente no guarda usuarios: guarda el `access_token` que devuelve el servidor y lo reenvía sin interpretarlo. Sirve el mismo JWT o token que ya emite la API.

Solo la variante **Soporte** muestra el login; las variantes para clientes lo ocultan.

| Ruta | Método | Cuándo |
|---|---|---|
| `/api/login-options` | GET | Al abrir el diálogo de login |
| `/api/login` | POST | Al confirmar usuario y contraseña, y al enviar el código de 2FA |
| `/api/currentUser` | POST | Al iniciar el programa con una sesión guardada |
| `/api/logout` | POST | Al cerrar sesión |

### GET /api/login-options

Devolver un array de strings. Sin proveedores externos: `[]`.

Cada entrada `"oidc/<nombre>"` agrega un botón "entrar con <nombre>". Usar OIDC implica además el flujo `/api/oidc/auth`, que este documento no cubre.

**Google es la excepción:** `"oidc/google"` no usa ese flujo sino uno propio (`src/hbbs_http/account/google.rs`), con vuelta a un puerto de la misma PC. El cliente pide `/api/login-options?google=1` para avisar que lo sabe usar; sin ese parámetro (versiones anteriores) hay que devolver `[]`.

| Ruta | Método | Qué hace |
|---|---|---|
| `/api/google?puerto=&desafio=&id=` | GET | La abre el navegador. Lleva a Google y vuelve a `http://127.0.0.1:<puerto>/callback` con `?code=` o `?error=` (`google`, `cuenta_desactivada`, `sin_cuenta`, `cancelado`) |
| `/api/google/canje` | POST | `{ "code", "verificador" }` (PKCE S256). Responde lo mismo que `/api/login`, con `"info": {}` dentro de `user` |

### POST /api/login

Pedido:

```json
{
  "username": "juan",
  "password": "su-contraseña",
  "id": "123456789",
  "uuid": "ZGVhZGJlZWY...",
  "autoLogin": true,
  "type": "account",
  "deviceInfo": { "os": "windows", "type": "client", "name": "PC-JUAN" }
}
```

Respuesta correcta:

```json
{
  "type": "access_token",
  "access_token": "<token de la API de Memosoft>",
  "user": {
    "name": "juan",
    "display_name": "Juan Pérez",
    "email": "juan@memosoft.ar",
    "note": "",
    "status": 1,
    "is_admin": false
  }
}
```

- `user.name`: nombre de usuario (clave).
- `display_name`: lo que se muestra.
- `status`: `1` normal, `0` deshabilitado, `-1` sin verificar.
- Credenciales incorrectas: HTTP 200 con `{"error": "Usuario o contraseña incorrectos"}`.

**Doble factor (opcional).** Si el usuario tiene 2FA, responder en lugar del token:

```json
{ "type": "email_check", "tfa_type": "tfa_check", "secret": "<id temporal del intento>", "user": { "name": "juan" } }
```

- Con `tfa_type: "tfa_check"` el cliente pide el código de la app autenticadora.
- Con `tfa_type` ausente o `"email_check"`, pide un código enviado por mail.
- Luego repite `POST /api/login` con:
  - `type: "email_code"`
  - `username` y `secret`
  - `verificationCode` (el código)
  - en TOTP, también `tfaCode`
- La respuesta final es la de token.
- Ojo: el cliente **no** acepta `"type": "tfa_check"` como tipo principal.

### POST /api/currentUser

- Cabecera: `Authorization: Bearer <token>`.
- Cuerpo: `{"id": "...", "uuid": "..."}`.
- Respuesta: el objeto `user` de arriba, sin envolver.
- Token vencido o inválido: **401**. El cliente borra la sesión y vuelve a pedir login.

### POST /api/logout

- Cabecera: `Authorization: Bearer <token>`.
- Cuerpo: `{"id": "...", "uuid": "..."}`.
- Invalidar el token si la API lo permite y responder 200.
- El cliente no lee la respuesta y espera 2 s como máximo.

---

## 4. Registro de equipos: sysinfo y heartbeat

Cada PC con el programa (las tres variantes, incluido el servicio de Windows) manda sus datos al arrancar y después un latido periódico. Con eso el panel sabe qué PCs existen, cuáles están en línea y si tienen una sesión abierta. Sin token.

### POST /api/sysinfo

Se envía al arrancar y cuando cambia el usuario de Windows logueado.

```json
{
  "id": "123456789",
  "uuid": "ZGVhZGJlZWY...",
  "version": "1.5.3",
  "hostname": "PC-RECEPCION",
  "username": "maria",
  "os": "windows / Windows 11 Pro - 10.0.26100",
  "cpu": "Intel(R) Core(TM) i5-10400, 2.9GHz, 12/6 cores",
  "memory": "15.86GB"
}
```

- `username` falta si no hay nadie logueado. En Windows nunca se envía `SYSTEM`.
- Respuesta: el texto plano **`SYSINFO_UPDATED`** (no JSON).
  - Con cualquier otra respuesta, el cliente reintenta cada 120 s.
  - Con `ID_NOT_FOUND`, reintenta en el próximo latido.
- Campos extra opcionales: si la variante define en `custom.txt` estas opciones, el cliente las agrega aquí. Sirve para que una PC llegue ya asignada a un cliente o a una libreta.
  - `preset-address-book-name`, `preset-address-book-tag`, `preset-address-book-alias`, `preset-address-book-note`
  - `preset-note`, `preset-device-name`, `preset-device-username`
- `/api/sysinfo_ver` no hace falta: el código solo la usa con servidores públicos de RustDesk.

### POST /api/heartbeat

```json
{ "id": "123456789", "uuid": "ZGVhZGJlZWY...", "ver": 1005003, "conns": [3, 7], "modified_at": 0 }
```

- Frecuencia:
  - cada 3 s mientras haya sesiones abiertas;
  - sin sesiones, cada 15 s. Se ajusta con la opción `api-idle-heartbeat-interval-seconds` (entre 15 y 300).
- Una PC está "en línea" si su último latido es reciente (por ejemplo, menos de 2 o 3 intervalos).
- `ver`: la versión en número.
- `conns`: identificadores internos de las sesiones abiertas. Solo aparece si hay alguna.
- `modified_at`: marca de la última configuración remota aplicada (0 si ninguna).

Respuesta: un objeto JSON, que puede ser `{}`. Cada clave es una orden opcional:

| Clave | Valor | Qué hace el cliente |
|---|---|---|
| `sysinfo` | cualquiera | Vuelve a enviar `/api/sysinfo` |
| `disconnect` | array de ids de `conns`, ej. `[7]` | Corta esas sesiones |
| `strategy` | `{"config_options": {"clave": "valor"}, "extra": {}}` | Aplica esas opciones de configuración. Valor vacío: vuelve al valor por defecto. |
| `modified_at` | número (ej. epoch) | El cliente lo guarda y lo devuelve; mandar `strategy` solo cuando difiera |

Por seguridad, `strategy` no puede cambiar el servidor, la clave, el api-server, el relay, la contraseña preestablecida, el 2FA ni las opciones de libreta preasignada: el cliente descarta esas claves.

---

## 5. Auditoría

La PC que **recibe** la conexión informa cada evento. Sin token.

Reglas comunes a todas las rutas de auditoría:
- Cada registro trae un `nonce` (UUID) único. **Deduplicar por `nonce`**: el cliente reintenta ante errores de red o 5xx (a los 10 s y a los 30 s, hasta 120 s en total).
- Un 4xx no se reintenta.
- Responder 200; el contenido no se lee.

### POST /api/audit/conn — conexiones

Se envían varios registros por sesión, en orden, con el mismo `conn_id` y `session_id`.

**1. Conexión entrante** (antes de autenticar):
```json
{ "action": "new", "ip": "181.10.20.30", "id": "123456789", "uuid": "...", "conn_id": 5, "session_id": 8812345, "nonce": "..." }
```

**2. Autenticada** (el técnico entró). Este registro no trae `action`:
```json
{ "peer": ["987654321", "Juan"], "type": 0, "primary_auth": 2, "two_factor": 1,
  "id": "123456789", "uuid": "...", "conn_id": 5, "session_id": 8812345, "nonce": "..." }
```

**3. Cierre:**
```json
{ "action": "close", "id": "123456789", "uuid": "...", "conn_id": 5, "session_id": 8812345, "nonce": "..." }
```

| Campo | Valores |
|---|---|
| `peer` | `[ID de quien se conectó, su nombre]` |
| `type` | `0` control remoto, `1` transferencia de archivos, `2` túnel TCP, `3` ver cámara, `4` terminal |
| `primary_auth` | `1` aceptó con clic, `2` contraseña temporal, `3` contraseña permanente, `4` cambio de lados |
| `two_factor` | `1` TOTP, `2` dispositivo de confianza (se omite si no hubo) |

La duración de la sesión es la diferencia entre "autenticada" y "cierre".

### POST /api/audit/file — archivos transferidos

```json
{
  "id": "123456789", "uuid": "...", "peer_id": "987654321", "conn_id": 5,
  "type": 0, "path": "C:\\Users\\maria\\Documents", "is_file": false,
  "info": "{\"ip\":\"181.10.20.30\",\"name\":\"Juan\",\"num\":3,\"files\":[[\"informe.pdf\",204800],[\"foto.jpg\",51200]]}",
  "nonce": "..."
}
```

- `type`: `0` RemoteSend, `1` RemoteReceive (nombres del código).
- `info` es un **string con JSON adentro**.
- `files` lista hasta los 10 archivos más grandes como `[nombre, bytes]`. `num` es el total de archivos.

### POST /api/audit/alarm — alarmas de seguridad

```json
{ "id": "123456789", "uuid": "...", "typ": 2, "info": "{\"ip\":\"...\"}", "conn_id": 5, "nonce": "..." }
```

| `typ` | Significado |
|---|---|
| 0 | IP fuera de la lista blanca |
| 1 | Más de 30 intentos de contraseña |
| 2 | 6 intentos en un minuto |
| 6 | Demasiados intentos desde un mismo prefijo IPv6 |
| 7 / 8 | Límite de intentos / concurrencia de login del terminal |
| 9 | Violación del alcance de la sesión |
| 10 | ID fuera de la lista blanca |

### PUT /api/audit — nota al final de la sesión (opcional)

Con token. Cuerpo `{"guid": "...", "note": "texto"}`. Permite que el técnico deje una nota al cerrar. Depende de que el servidor asigne un `guid` a la sesión (flujo de Server Pro). Se puede omitir.

---

## 6. Libreta de direcciones

Hay dos modos, y el cliente elige solo:
- Si `POST /api/ab/personal` responde **404**, usa el **modo simple**: una libreta por usuario, guardada como un bloque JSON.
- Si responde con un `guid`, usa el **modo avanzado**: varias libretas, compartidas con permisos.

**Recomendación:** empezar por el modo simple (dos rutas) y pasar al avanzado solo si hace falta compartir libretas entre técnicos.

Todas las rutas llevan `Authorization: Bearer <token>`.

### Modo simple

`POST /api/ab/personal` → **404**.

**GET /api/ab**: devuelve la libreta del usuario.

```json
{ "data": "{\"tags\":[\"Clinica Sur\"],\"peers\":[{\"id\":\"123456789\",\"username\":\"maria\",\"hostname\":\"PC-RECEPCION\",\"platform\":\"Windows\",\"alias\":\"Recepción\",\"tags\":[\"Clinica Sur\"],\"hash\":\"\"}],\"tag_colors\":\"{\\\"Clinica Sur\\\":4293467747}\"}" }
```

- `data` es un **string con JSON adentro**:
  - `tags`: array de etiquetas;
  - `peers`: array de PCs;
  - `tag_colors`: otro string JSON, de etiqueta a color ARGB entero.
- Libreta vacía: responder el texto `null`.
- Opcional: `licensed_devices` (número) limita la cantidad de PCs.

**POST /api/ab**: el cliente manda la libreta completa cada vez que el técnico la modifica: `{"data": "<mismo formato>"}`. Guardarla tal cual y responder 200 con cuerpo vacío o `null`.

Campos de cada PC: `id`, `username`, `hostname`, `platform` (`Windows`, `Linux`, `Mac OS`, `Android`), `alias`, `tags`, `hash`.

- `hash` guarda la contraseña recordada de esa PC, cifrada por el cliente. Si no se quiere almacenar, se puede vaciar al guardar.
- El estado "en línea" de cada PC **no** viene de la API: el cliente lo consulta al servidor de conexiones.

### Modo avanzado (resumen)

Para implementarlo, tomar los formatos exactos de `flutter/lib/models/ab_model.dart`.

| Ruta | Método | Para qué |
|---|---|---|
| `/api/ab/personal` | POST | `{"guid": "..."}` de la libreta personal |
| `/api/ab/settings` | POST | `{"max_peer_one_ab": N}` (0 = sin límite) |
| `/api/ab/shared/profiles?current=&pageSize=` | POST | Libretas compartidas con el usuario: `{total, data: [{guid, name, owner, note, rule}]}`; `rule` 1 lectura, 2 lectura/escritura, 3 control total |
| `/api/ab/peers?current=&pageSize=&ab=<guid>` | POST | PCs de una libreta, paginado |
| `/api/ab/tags/<guid>` | POST | Etiquetas `[{name, color}]` |
| `/api/ab/peer/add/<guid>` | POST | Agregar PC |
| `/api/ab/peer/update/<guid>` | PUT | Modificar PC (alias, etiquetas, nota, hash) |
| `/api/ab/peer/<guid>` | DELETE | Borrar PCs (cuerpo: array de IDs) |
| `/api/ab/tag/add/<guid>`, `/api/ab/tag/rename/<guid>`, `/api/ab/tag/update/<guid>` | POST / PUT / PUT | Crear, renombrar y cambiar color de etiquetas |
| `/api/ab/tag/<guid>` | DELETE | Borrar etiquetas |

---

## 7. Usuarios, grupos y PCs accesibles

Alimenta la pestaña de grupos/dispositivos de la variante Soporte: la lista de PCs que cada técnico puede ver, según los permisos de Memosoft. Con token. Todas son `GET` paginadas y responden `{"total": N, "data": [...]}`.

| Ruta | Parámetros extra | Elementos de `data` |
|---|---|---|
| `/api/users` | `accessible=&status=1` | Usuarios visibles: `{name, display_name, email, note, status, is_admin}` |
| `/api/peers` | `accessible=&status=1` | PCs accesibles (ver abajo) |
| `/api/device-group/accessible` | — | Grupos de PCs: `{name}` |

Elemento de `/api/peers`:

```json
{
  "id": "123456789",
  "info": { "username": "maria", "os": "windows / Windows 11 Pro - 10.0.26100", "device_name": "PC-RECEPCION" },
  "user": "juan",
  "user_name": "juan",
  "device_group_name": "Clinica Sur",
  "note": "PC de recepción",
  "status": 1
}
```

Lo natural es armar `/api/peers` con lo recibido en `/api/sysinfo`, más la asignación de cada PC a un cliente (grupo) en el sistema de Memosoft.

Si `/api/users` responde `{"error": "Admin required!"}`, el cliente lo tolera y sigue.

---

## 8. Rutas que se pueden omitir

Si una de estas rutas responde 404, el cliente sigue funcionando:

| Ruta | Para qué sirve | Motivo para omitirla |
|---|---|---|
| `/api/sysinfo_ver` | Evitar reenviar sysinfo sin cambios | Solo se usa con servidores públicos |
| `/api/oidc/auth`, `/api/oidc/callback` | "Entrar con Microsoft, GitHub…" | Se usa usuario y contraseña de Memosoft, o Google (sección de `/api/login-options`) |
| `/api/record` | Subir grabaciones de sesión | Función de Server Pro, no necesaria |
| `/api/devices/cli`, `/api/devices/deploy` | Despliegue masivo por línea de comandos | Se distribuyen instaladores |
| `/api/switch` | Cambio de servidor firmado | No aplica |
| `/api/audit` (PUT) | Nota al final de la sesión | Opcional (sección 5) |

---

## 9. Plan de implementación sugerido

**Fase 1 — Panel de PCs e historial** (sin login; solo backend + panel web):
1. `POST /api/sysinfo` → guardar o actualizar la PC por `id` + `uuid`; responder `SYSINFO_UPDATED`.
2. `POST /api/heartbeat` → guardar la hora del último latido; responder `{}`.
3. `POST /api/audit/conn`, `/api/audit/file`, `/api/audit/alarm` → guardar, deduplicando por `nonce`.
4. Agregar `"api-server"` en `custom_client.py` a las tres variantes y recompilar.
5. Panel: PCs en línea, hardware, historial de sesiones por técnico y por cliente.

**Fase 2 — Login de técnicos** (variante Soporte):
1. `GET /api/login-options` → `[]`.
2. `POST /api/login`, `POST /api/currentUser`, `POST /api/logout` sobre el login existente.
3. Libreta en modo simple: `POST /api/ab/personal` → 404, más `GET`/`POST /api/ab`.

**Fase 3 — PCs por cliente y libretas compartidas** (opcional):
1. `/api/peers`, `/api/users`, `/api/device-group/accessible` con los permisos de Memosoft.
2. Libreta en modo avanzado, si se necesita compartir entre técnicos.
3. Órdenes remotas desde el panel: `disconnect` y `strategy` en la respuesta del heartbeat.

**Cómo probar:**
- Levantar la API en una URL de prueba.
- Para no recompilar en cada prueba: en una PC con la variante **Soporte** instalada, cargar la URL en *Ajustes → Red → Servidor API*. Esto funciona solo si la variante no fija `api-server` en `override-settings`.
- Mirar los logs del cliente en `%APPDATA%\MemosoftRemoto\log`: los fallos de heartbeat se registran como "Heartbeat failed".

**Alternativa sin programar:** el proyecto de la comunidad [lejianwen/rustdesk-api](https://github.com/lejianwen/rustdesk-api) (Go, licencia MIT, Docker, puerto 21114) ya implementa:
- login, libretas compartidas y grupos;
- registros de login, conexión y archivos;
- panel de administración, LDAP/AD y OIDC.

Puede servir como referencia, o usarse directamente si los usuarios de Memosoft están en LDAP/AD. Hay que revisarlo antes de ponerlo en producción.

---

## 10. Seguridad y privacidad

- Se recopilan datos de las PCs de los clientes: usuario de Windows, hardware, IP e historial. Conviene informarlo en las condiciones del servicio.
- Las rutas de equipo no llevan token: cualquiera que conozca la URL puede enviar datos falsos. Validar formatos, limitar tasa y no confiar en `hostname`/`username` para decisiones de seguridad.
- La respuesta del heartbeat puede cortar sesiones y cambiar opciones en todas las PCs. Proteger el panel que genera esas órdenes como un acceso de administrador.
- HTTPS con certificado válido. Por defecto el cliente verifica el certificado; la opción `allow-insecure-tls-fallback` le permite seguir aunque la verificación falle. No habilitarla.

---

## 11. Fuentes

**Código del fork** (`D:\dev\rustdesk_memo`):

| Archivo | Contenido |
|---|---|
| `src/common.rs` | `get_api_server`, `get_audit_server`, `get_sysinfo`, peticiones HTTP |
| `src/hbbs_http/sync.rs` | sysinfo, heartbeat, `strategy`, `disconnect`, opciones bloqueadas |
| `src/server/connection.rs` | Auditoría de conexiones, archivos y alarmas (`post_conn_audit`, `post_file_audit`, `post_alarm_audit`) |
| `src/ui_interface.rs` | `deviceInfo` del login |
| `flutter/lib/models/user_model.dart` | `/api/login`, `/api/currentUser`, `/api/logout`, `/api/login-options` |
| `flutter/lib/common/widgets/login.dart` | Flujo de 2FA |
| `flutter/lib/common/hbbs/hbbs.dart` | Formatos `LoginRequest`, `LoginResponse`, `UserPayload`, `PeerPayload`, `AbProfile` |
| `flutter/lib/models/ab_model.dart` | Libreta de direcciones, modos simple y avanzado |
| `flutter/lib/models/group_model.dart` | `/api/users`, `/api/peers`, `/api/device-group/accessible` |
| `flutter/lib/common/widgets/dialog.dart` | `PUT /api/audit` (nota de sesión) |

**Web:**
- [lejianwen/rustdesk-api](https://github.com/lejianwen/rustdesk-api) — implementación libre de la API server.
- [RustDesk Server Pro — documentación](https://rustdesk.com/docs/en/self-host/rustdesk-server-pro/) — producto oficial que provee esta API (consola web en el puerto 21114).
