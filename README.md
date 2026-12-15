# Lain Terminal

Tema para Windows Terminal con Monocraft, un indicador de colores y atajos de Git. Se aplica al usuario actual.

## Instalar en otro equipo

Abre Windows Terminal una vez. Necesitas Git y GitHub CLI con acceso a este repositorio privado. Desde PowerShell ejecuta

```powershell
gh auth login
gh repo clone jekooo2814/lain-terminal
cd lain-terminal
.\instalar.ps1
```

Si ya has iniciado sesión, omite el primer comando. Cierra y abre Windows Terminal. Si la fuente tarda en aparecer, cierra la sesión de Windows y vuelve a entrar. Ejecuta el instalador con Windows PowerShell 5.1 en Windows x64. Descarga Clink para CMD y comprueba su SHA-256. La ventana inicial de Windows Terminal queda en 105 columnas y 38 filas. Requiere que PowerShell permita ejecutar perfiles locales y que settings.json sea JSON válido sin comentarios.

## Atajos

| Comando | Acción |
| --- | --- |
| gs | Estado corto y rama |
| gd | Diferencias sin preparar |
| gb | Lista de ramas |
| glog | Historial gráfico de 15 commits |
| ruta | Directorio actual |
| ayudaGit | Recordatorio de atajos |

Ambas consolas muestran la rama en repositorios Git. El segmento azul cambia a $! si falla el comando. La bienvenida muestra a Lain junto a una ficha local en ventanas de al menos 74 columnas y 23 filas. Para actualizar los datos tras cambiar de equipo o versión ejecuta .\ficha.ps1 desde PowerShell. Los datos se guardan fuera del repositorio. Los atajos admiten argumentos de Git.

## Volver atrás

En %LOCALAPPDATA%\LainTerminal\backup se guardan settings.json y los perfiles que ya existían. Para conservar ediciones posteriores compara las copias antes de restaurar. Quita la línea que carga LainTerminal\shell.ps1 de cada perfil de PowerShell y elimina el valor AutoRun de HKCU\Software\Microsoft\Command Processor solo si apunta a LainTerminal\inicio.cmd. Restaura settings.json en la carpeta de configuración de Windows Terminal. La fuente puede conservarse.

## Fuente
Wired Pixel deriva de [Monocraft Nerd Fonts 4.2.1](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1). Incluye los separadores Powerline y un juego de caracteres braille añadido para los retratos. Licencia SIL OFL 1.1 en OFL.txt.



El instalador descarga el [paisaje de Minecraft con cerezos de PLAICraft](https://plaicraft.ai/bg_cherry_grove_frame.png) y verifica su SHA-256. La ventana tiene una opacidad del 65 % y el fondo desenfocado del 36 %. Arrastra la zona libre de la fila transparente para mover la ventana. La pestaña activa muestra un título corto. Ctrl + Alt + F alterna el modo de enfoque.



