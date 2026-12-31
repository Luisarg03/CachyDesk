# Restaurar CachyDesk con Pi

Esta guía aplica cuando el usuario pide restaurar su escritorio. Presentá las opciones por chat y no escribas cambios, instales paquetes ni descargues imágenes sin su confirmación. Si estás manteniendo el repo, probá `restore.py` con `--config-dir` apuntando a un directorio temporal, no al escritorio real. El repo es público: no leas credenciales de Pi ni agregues claves, rutas personales, historiales, respaldos o preferencias locales a los archivos versionados.

## Preparar el plan

1. Comprobá que el usuario no sea `root` y que esté instalado `cachyos-hypr-noctalia`. Si falta el preset, detenete; el restaurador no instala ni reemplaza el escritorio base.
2. Usá `pacman -Q` para distinguir lo instalado de lo que falta. Ofrecé las apps de `packages.txt` que falten. Dolphin y Kitty ya son dependencias del preset. Ofrecé también VS Code de Microsoft (`visual-studio-code-bin`, AUR) si falta el comando `code`. No desinstales apps.
3. Preguntá si quiere restaurar los atajos del repo o conservar los que ya tiene para personalizarlos por chat. En el segundo caso usá `--keep-binds`: conserva los archivos de atajos y sus variables si ya existen, o instala los del preset si faltan. No cambies un atajo sin mostrar qué se reemplaza y guardar una copia del archivo afectado fuera del repo.
4. Ofrecé `portable` como opción automática. Para `benq-ex2710q`, verificá mediante `hyprctl -j monitors` que el monitor BenQ EX2710Q esté conectado a `DP-1`. Si no podés verificarlo, usá `portable`. No cambies de perfil sin confirmación.
5. Preguntá si quiere configurar Wallhaven. Si acepta, ofrecé resolución mínima, proporción, categorías y búsquedas. Mostrá los valores por defecto de `wallpaper/env.example`. No leas ni copies archivos personales para completar las opciones. Si faltan `curl` o `jq`, agregalos como requisitos al plan.

Ejecutá `python3 restore.py --profile portable` para mostrar el plan sin escribir, con el perfil elegido y `--keep-binds` si corresponde. No sigas si el parche no aplica al preset. Resumí las apps, los archivos que se reemplazan y lo que queda intacto. Pedí confirmación antes de continuar.

## Aplicar el plan aprobado

- Para repos oficiales, mostrá `sudo pacman -Syu --needed` seguido únicamente de los paquetes faltantes aprobados, para que el usuario lo ejecute en su terminal. Aclarale que `-Syu` también puede actualizar el sistema. Que revise la transacción y confirme ahí; no uses `--noconfirm`, no envíes respuestas automáticas y no pidas contraseñas ni claves por chat. Antes de seguir, verificá qué quedó instalado con `pacman -Q`.
- Si el usuario aprobó la [fuente AUR](https://aur.archlinux.org/packages/visual-studio-code-bin) de VS Code y `paru` está disponible, indicá `paru -S --needed visual-studio-code-bin` para revisar la receta e instalarla en una terminal. Si aparecen varios proveedores, la opción aprobada es `visual-studio-code-bin`, no VSCodium. Verificá después que `code` esté disponible. Si falta `paru`, no lo instales sin autorización.
- `Super+C` abre VS Code en los atajos guardados. Si `code` no está disponible, detené esa opción: resolvé la instalación o volvé a presentar el plan con `--keep-binds` y pedí confirmación.
- Con la sesión gráfica cerrada y desde una TTY, verificá que el destino coincida con la vista previa y repetí el comando aprobado con `--apply`. Si cambió el destino, mostrá un plan nuevo y pedí confirmación. No cierres Hyprland por el usuario. El restaurador guarda una copia de los archivos que reemplaza y muestra su ruta.
- Si el usuario eligió Wallhaven, escribí los valores aprobados, en formato literal `CLAVE=valor`, en `cachydesk/wallpaper/env.conf` bajo `${XDG_CONFIG_HOME:-$HOME/.config}`, con permisos `600`. Usá solo las variables de `wallpaper/env.example`, sin comillas ni comandos. No leas ni reemplaces un archivo existente sin permiso y no guardes credenciales. Con los atajos restaurados, `Super+Shift+Alt+W` descarga un fondo; `Super+Shift+W` sigue abriendo el panel de Noctalia. Si se conservaron los atajos del preset, no agregues el de Wallhaven sin permiso.
- Al volver a la sesión gráfica, comprobá `hyprctl configerrors`, el perfil en `hyprctl monitors` y los atajos elegidos. Probá la descarga de Wallhaven solo si el usuario lo pide. No recuperes ni publiques fondos previos.

No instales widgets personalizados todavía. No restaures extensiones, perfiles ni credenciales de Pi o VS Code.
