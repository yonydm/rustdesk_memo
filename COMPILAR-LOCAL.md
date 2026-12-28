# Compilar MemosoftRemoto en Windows (local)

Guía para compilar el cliente **MemosoftRemoto** en tu PC, sin depender de GitHub Actions.
Las versiones son las mismas que usa el workflow `.github/workflows/memosoft-windows.yml`; si usás otras, lo más probable es que falle.

**Tiempos aproximados**

| Etapa | Primera vez | Siguientes veces |
|---|---|---|
| Instalar herramientas | ~1 h | — |
| Librerías vcpkg (video/audio) | 30–60 min | ya quedan instaladas |
| Compilar Rust (`librustdesk.dll`) | 20–30 min | 5–10 min (incremental) |
| Compilar Flutter + empaquetar | ~5 min | 2–3 min |
| Cambios de diseño con `flutter run` | — | ~1 segundo (hot reload) |

> Trabajá siempre en `D:\dev\rustdesk_memo` (es el que está conectado con GitHub).

---

## Parte 1 — Instalar herramientas (una sola vez)

### 1.1 Visual Studio 2022 Build Tools
- Descargar: https://visualstudio.microsoft.com/visual-cpp-build-tools/
- En el instalador marcar **"Desarrollo para el escritorio con C++"** (incluye MSVC y Windows SDK).

### 1.2 Python 3
- Descargar de https://www.python.org/downloads/windows/
- Durante la instalación marcar **"Add python.exe to PATH"**.
- Hoy tenés solo el alias de Microsoft Store, que no sirve. Si después de instalar `python` sigue abriendo la Store:
  *Configuración → Aplicaciones → Configuración avanzada de aplicaciones → Alias de ejecución de aplicaciones* → desactivar `python.exe` y `python3.exe`.
- Verificar: `python --version`

### 1.3 Rust 1.75
- Descargar `rustup-init.exe` de https://rustup.rs e instalar con las opciones por defecto.
- Luego, en una terminal nueva:
  ```powershell
  rustup toolchain install 1.75
  rustup default 1.75
  rustup component add rustfmt
  ```
- Verificar: `rustc --version` → debe decir `1.75.x`

### 1.4 LLVM 15.0.6
- Descargar `LLVM-15.0.6-win64.exe` de https://github.com/llvm/llvm-project/releases/tag/llvmorg-15.0.6
- Instalar en `C:\Program Files\LLVM`.
- Crear la variable de entorno del sistema:
  `LIBCLANG_PATH = C:\Program Files\LLVM\bin`

### 1.5 Flutter 3.24.5
- Descargar: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.24.5-stable.zip
- Descomprimir en `C:\flutter` (debe quedar `C:\flutter\bin\flutter.bat`).
- Agregar `C:\flutter\bin` al **PATH**.
- Verificar: `flutter --version` → `3.24.5`, y `flutter doctor` (lo importante es que la línea de *Visual Studio* esté en verde).

### 1.6 Motor de Flutter modificado por RustDesk + parche
RustDesk usa un motor de Flutter propio para Windows. Una sola vez:

```powershell
flutter precache --windows
cd $env:TEMP
Invoke-WebRequest -Uri https://github.com/rustdesk/engine/releases/download/main/windows-x64-release.zip -OutFile windows-x64-release.zip
(Get-FileHash windows-x64-release.zip -Algorithm SHA256).Hash
# Debe dar: EC8CABF36EE4FF24C8D98DE25B00E70781EB03876265AEE84D0FE554A110036E
Expand-Archive windows-x64-release.zip -DestinationPath windows-x64-release -Force
Copy-Item -Force windows-x64-release\* C:\flutter\bin\cache\artifacts\engine\windows-x64-release\
```

Parche de Flutter (desde **Git Bash**):
```bash
cp /d/dev/rustdesk_memo/.github/patches/flutter_3.24.4_dropdown_menu_enableFilter.diff /c/flutter/
cd /c/flutter && git apply flutter_3.24.4_dropdown_menu_enableFilter.diff
```

### 1.7 vcpkg (librerías de video y audio)
Debe estar en una ruta corta, por eso `C:\vcpkg`:
```powershell
git clone https://github.com/microsoft/vcpkg C:\vcpkg
cd C:\vcpkg
git checkout 9e593bb18ea69cc5095e012465dcd675a822ed0d
.\bootstrap-vcpkg.bat
```
Crear la variable de entorno del sistema:
`VCPKG_ROOT = C:\vcpkg`

Instalar las librerías (lee `vcpkg.json` del proyecto; tarda 30–60 min la primera vez):
```powershell
cd D:\dev\rustdesk_memo
C:\vcpkg\vcpkg install --triplet x64-windows-static --x-install-root=C:\vcpkg\installed
```

> Después de crear variables de entorno, **cerrá y abrí de nuevo** la terminal (o VS Code).

---

## Parte 2 — Preparar el proyecto (una sola vez)

### 2.1 Traer `hbb_common`
El clon de `D:\dev\rustdesk_memo` se hizo sin submódulos, así que `libs\hbb_common` está vacía:
```powershell
cd D:\dev\rustdesk_memo
git submodule update --init --recursive
```

### 2.2 Archivos del "bridge" (Rust ↔ Flutter)
Estos archivos se generan con una herramienta en versión exacta que es difícil de instalar. **No hace falta**: GitHub ya los genera en cada corrida.
1. Entrar a cualquier corrida exitosa de *MemosoftRemoto - Windows x64* en
   https://github.com/yonydm/rustdesk_memo/actions
2. En **Artifacts**, descargar **`bridge-artifact`** (no el `-flutter-3.44`).
3. Descomprimir el zip **en la raíz** de `D:\dev\rustdesk_memo`. Tiene que dejar estos archivos:
   - `src\bridge_generated.rs`
   - `src\bridge_generated.io.rs`
   - `flutter\lib\generated_bridge.dart`
   - `flutter\lib\generated_bridge.freezed.dart`

> Solo hay que volver a bajarlos si se actualiza el código de RustDesk (cambios en `src/flutter_ffi.rs`).

### 2.3 Dependencias de Python para el empaquetador
```powershell
cd D:\dev\rustdesk_memo\libs\portable
pip install -r requirements.txt
```

---

## Parte 3 — Compilar el instalador

Todo desde `D:\dev\rustdesk_memo`.

### 3.1 Aplicar la marca (nombre, servidor y clave)
Desde **Git Bash** (es idempotente, se puede correr siempre):
```bash
cd /d/dev/rustdesk_memo
bash res/memosoft/branding.sh
```
Debe mostrar: `Marca aplicada: MemosoftRemoto -> remoto.memosoft.ar`

### 3.2 Compilar
En **PowerShell**:
```powershell
cd D:\dev\rustdesk_memo\flutter
flutter pub get --enforce-lockfile
cd ..
python build.py --portable --flutter --skip-portable-pack --hwcodec --vram
```
Resultado: `flutter\build\windows\x64\runner\Release\`

### 3.3 Renombrar y empaquetar en un solo `.exe`
```powershell
cd D:\dev\rustdesk_memo
Remove-Item -Recurse -Force .\dist -ErrorAction SilentlyContinue
Copy-Item -Recurse .\flutter\build\windows\x64\runner\Release .\dist

# Obligatorio: el instalador busca <nombre-de-la-app>.exe
Rename-Item .\dist\rustdesk.exe MemosoftRemoto.exe

cd libs\portable
python generate.py -f ..\..\dist\ -o . -e ..\..\dist\MemosoftRemoto.exe
cd ..\..
Move-Item -Force .\target\release\rustdesk-portable-packer.exe .\MemosoftRemoto-1.5.3-x86_64.exe
```
Resultado final: `D:\dev\rustdesk_memo\MemosoftRemoto-1.5.3-x86_64.exe`

**Opcionales** (los incluye la versión de GitHub; sin ellos el programa funciona igual):
- *Modo privacidad*: bajar el artifact `topmostwindow-artifacts-x64` de una corrida y copiar `WindowInjection.dll` dentro de `dist\` antes de empaquetar.
- *Monitor virtual*: bajar https://github.com/rustdesk-org/rdev/releases/download/usbmmidd_v2/usbmmidd_v2.zip, descomprimir y copiar la carpeta `usbmmidd_v2` dentro de `dist\` (borrando `Win32`, `deviceinstaller.exe`, `deviceinstaller64.exe` y `usbmmidd.bat`).

---

## Parte 4 — Atajos para no esperar

### Solo cambié diseño (archivos `.dart`: colores, textos, pantallas)
No hace falta recompilar Rust:
```powershell
python build.py --portable --flutter --skip-portable-pack --hwcodec --vram --skip-cargo
```
y repetir el paso 3.3. Tarda 2–3 minutos.

### Probar cambios de diseño al instante (hot reload)
1. Una vez, compilar Rust en modo debug:
   ```powershell
   cd D:\dev\rustdesk_memo
   cargo build --features flutter --lib
   ```
2. Ejecutar la app en modo desarrollo:
   ```powershell
   cd flutter
   flutter run -d windows
   ```
3. Editás un `.dart` (por ejemplo los colores en `flutter\lib\common.dart`, clase `MyTheme`), guardás y apretás **`r`** en la consola: el cambio aparece en ~1 segundo. **`R`** reinicia la app, **`q`** sale.

### Cambié código Rust (`src\...`)
Repetir 3.2 y 3.3. Cargo recompila solo lo que cambió (5–10 min).

---

## Dónde está cada cosa de la marca

| Qué | Archivo |
|---|---|
| Nombre, servidor y clave | `res\memosoft\branding.sh` (se aplica sobre `libs\hbb_common\src\config.rs`) |
| Colores | `flutter\lib\common.dart` → clase `MyTheme` (`accent = 0xFFF97316`) |
| Logo de la pantalla principal | `flutter\assets\logo.png` (máx. 300×60 visible) |
| Ícono de la app / bandeja | `flutter\assets\icon.png`, `icon.ico`, `icon.svg`, `res\icon.ico`, `res\tray-icon.ico`, `flutter\windows\runner\resources\app_icon.ico` |
| Datos del `.exe` (empresa, producto) | `flutter\windows\runner\Runner.rc`, `libs\portable\Cargo.toml` |

> `.gitignore` ignora los `.png`: si cambiás el logo o el ícono y querés subirlo a GitHub, hay que agregarlos con `git add -f`.

---

## Problemas comunes

| Síntoma | Causa / solución |
|---|---|
| `Couldn't find VCPKG_ROOT` | Falta la variable `VCPKG_ROOT` o no reabriste la terminal. |
| `Unable to find libclang` | Falta `LIBCLANG_PATH` apuntando a `C:\Program Files\LLVM\bin`. |
| Errores en `generated_bridge.dart` / `bridge_generated.rs` no existe | Falta el paso 2.2 (bajar `bridge-artifact`). |
| `flutter pub get --enforce-lockfile` falla | La versión de Flutter no es 3.24.5. |
| `error: package ... requires rustc 1.xx` | No estás en Rust 1.75 (`rustup default 1.75`). |
| Al instalar: "Windows no puede encontrar ...\MemosoftRemoto.exe" | Te salteaste el `Rename-Item` del paso 3.3. |
| `python` abre la Microsoft Store | Desactivar los alias (ver 1.2). |
| Errores de rutas demasiado largas en vcpkg | `git config --system core.longpaths true` y mantener vcpkg en `C:\vcpkg`. |
