# Validación de CachyDesk en VM

La restauración se probó de punta a punta en QEMU/KVM con la ISO live de CachyOS `261123`, un usuario nuevo y `cachyos-hypr-noctalia 1.2.6-2`. Se usaron Hyprland `0.57.2-6`, Noctalia `5.8.0-1` y Pi `1.12.0` con un proveedor de IA real, sin respuestas pregrabadas ni extensiones del usuario.

## Qué se comprobó

| Paso | Resultado |
| --- | --- |
| Preparar Pi | `install-pi.sh` instaló Node.js, npm y Pi en la VM. |
| Elegir y confirmar | Pi detectó apps faltantes, preguntó preferencias y mostró la vista previa. Los archivos de Hyprland no cambiaron en esa etapa. La conversación se retomó con `--continue`. |
| Instalar apps | Se instaló `swayimg`; `jq` ya estaba y `btop` no se instaló. Se revisó e instaló `visual-studio-code-bin` con `paru` en una TTY. VS Code abrió sin iniciar sesión ni importar preferencias. |
| Aplicar y repetir | Pi aplicó el perfil `portable`, restauró los atajos, generó el respaldo y guardó filtros de Wallhaven sin credenciales y con permisos `600`. Reaplicar informó `Nothing to change.`. En otro destino, `--keep-binds` conservó los archivos de atajos y variables existentes. |
| Arrancar el escritorio | Hyprland no reportó errores de configuración y detectó el monitor virtual a 1280×800. Las teclas reales abrieron VS Code (`Super+C`) y el selector de Noctalia (`Super+Shift+W`). `Super+Shift+Alt+W` descargó un JPEG de Wallhaven y Noctalia lo aplicó. |

## Cómo repetir la comprobación

Seguí el [inicio rápido](../README.md#inicio-rápido) en una VM con el preset instalado. Elegí `portable`, revisá que la vista previa no escriba archivos, instalá solo las apps elegidas y aplicá con Hyprland cerrado. La guía publicada deja las confirmaciones de Pacman en la terminal: una respuesta automática podría contestar una pregunta distinta de la confirmación final. Para comprobar `--keep-binds` por separado, usá `--config-dir` con un directorio temporal que ya contenga `hypr/config/binds.lua` y `hypr/config/variables.lua`, y verificá que ambos queden intactos.

La prueba cubre la restauración sobre el preset en una ISO live. No cubre el instalador Calamares, DDC/CI en un BenQ físico, sincronización de VS Code ni widgets personalizados. No se incluyen credenciales, sesiones, capturas ni registros privados de la VM en el repo.
