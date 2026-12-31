# CachyDesk

Restaurá un escritorio **CachyOS + Hyprland + Noctalia** después de reinstalar. Pi te guía por chat en la terminal: elegís qué apps instalar, qué atajos conservar y cómo configurar el monitor y los fondos. CachyDesk aplica un parche sobre el preset de CachyOS; no instala el escritorio base ni hace copias de tus datos.

## Inicio rápido

1. Instalá CachyOS con el preset **Hyprland + Noctalia** (`cachyos-hypr-noctalia`). Necesitás `git` y `python3`. Hacé la restauración con tu usuario de escritorio, no como `root`.
2. Cloná este repo y prepará Pi:

   ```bash
   git clone https://github.com/Luisarg03/CachyDesk.git
   cd CachyDesk
   bash install-pi.sh
   ```

   El instalador reutiliza Pi si ya está disponible; si no, instala Pi y, si hacen falta, Node.js y npm. La instalación de esos paquetes puede actualizar el sistema y pide confirmación en la terminal.
3. Abrí Pi desde el repo con el comando que imprime el instalador. Configurá tu proveedor en Pi (`/login` si lo admite); no pegues claves en el chat ni las guardes en el repo. Pedile: **«Ayudame a restaurar mi escritorio con CachyDesk»**.
4. Elegí las apps que falten, los atajos, el perfil de monitor y, si querés, los filtros de Wallhaven. Pi muestra la vista previa y te indica cómo instalar las apps aprobadas en una terminal. VS Code se instala limpio: CachyDesk no inicia sesión ni copia ajustes o extensiones.
5. Cerrá Hyprland antes de aplicar los archivos. Desde una TTY, volvé al repo y retomá la última conversación con `pi --continue` (o `~/.local/bin/pi --continue` si no está en `PATH`). Si tenés varias sesiones, usá `pi --resume` para elegir la correcta. Verificá que el destino sea el mismo de la vista previa. Al volver al escritorio, revisá `hyprctl configerrors`, `hyprctl monitors` y los atajos elegidos.

La guía que sigue Pi está en [AGENTS.md](AGENTS.md). Las decisiones se toman en el chat; las contraseñas y confirmaciones de los gestores de paquetes quedan en la terminal.

## Qué restaura

| Opción | Resultado |
| --- | --- |
| Atajos guardados | `Super+C` abre VS Code; `Super+Shift+W` abre el selector nativo de Noctalia; `Super+Shift+Alt+W` descarga y aplica un fondo de Wallhaven. También restaura los workspaces 1–4, el 9 para juegos y los atajos de captura. |
| Conservar atajos (`--keep-binds`) | Deja intactos `binds.lua` y `variables.lua` si existen; usa los del preset si faltan. Aplica el resto del perfil, pero no añade el atajo de Wallhaven. |
| Monitor `portable` | Usa el modo preferido, posición automática y escala automática, sin fijar un conector. Es la opción por defecto. |
| Monitor `benq-ex2710q` | Para un BenQ EX2710Q verificado en `DP-1`: 2560×1440 a 165 Hz, escala 1, sRGB y DDC/CI. |

Las capturas anotadas de Noctalia se guardan en `Capturas` dentro de tu carpeta de imágenes. Creá el directorio si no existe. Wallhaven requiere `curl` y `jq`; los filtros se guardan localmente en `cachydesk/wallpaper/env.conf` bajo `${XDG_CONFIG_HOME:-$HOME/.config}`. Podés partir del [ejemplo](wallpaper/env.example). Se descargan fondos nuevos; no se recuperan imágenes anteriores.

## Vista previa y respaldo

Podés revisar el plan sin Pi. Solo `--apply` escribe en el destino:

```bash
python3 restore.py --profile portable
```

Para ensayar sin tocar tu escritorio, usá un destino temporal:

```bash
prueba=$(mktemp -d)
python3 restore.py --profile portable --config-dir "$prueba" --apply
```

El destino normal es `${XDG_CONFIG_HOME:-$HOME/.config}`. Si el preset de `/etc/skel/.config` no coincide con `desktop.patch`, el restaurador se detiene antes de escribir. No fuerces el parche ni reemplaces tu configuración a mano para sortear el error.

Para revertir una aplicación, usá la ruta de respaldo que imprimió esa ejecución bajo `.cachydesk-backups/`. Con Hyprland cerrado, copiá el contenido de `previous/`, si existe, sobre el mismo destino respetando las rutas. `new-files.txt` enumera los archivos que se crearon: revisalos antes de quitarlos. Este respaldo no incluye apps ni `env.conf`.

## Alcance y mantenimiento

- Solo restauración. No hace inventario automático ni guarda archivos personales, credenciales, perfiles de apps, fondos, launchers de juegos o preferencias locales. Guardá tus datos y ajustes personales por separado antes de formatear.
- `desktop.patch` contiene el cambio sobre el preset; `profiles/` separa los ajustes de hardware. Revisá la vista previa después de actualizar CachyOS. Al versionar cambios, inspeccioná también el historial: `.gitignore` no retira datos ya publicados.
- Los widgets personalizados quedan para una versión futura y tendrán sus propios repositorios.
- Base verificada: `cachyos-hypr-noctalia 1.2.6-2`, Hyprland `0.57.2-6` y Noctalia `5.8.0-1`. Son versiones probadas, no pines. Leé el [informe de validación](docs/validacion.md) para ver qué cubrió la VM.

## Origen del preset

[`desktop.patch`](desktop.patch) contiene modificaciones sobre el preset [CachyOS Hyprland + Noctalia](https://github.com/CachyOS/cachyos-hypr-noctalia). El paquete de CachyOS declara `GPL-1.0-only`; el [texto de esa licencia](LICENSES/GPL-1.0-only.txt) acompaña al material del preset incluido en el parche.
