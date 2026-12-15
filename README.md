# Lain Terminal

Tema para Windows Terminal con Monocraft, un retrato ASCII de Lain y atajos de Git. Se aplica al usuario actual.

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

Ambas consolas muestran la rama en repositorios Git. El segmento azul cambia a $! si falla el comando. Los retratos se alternan en sesiones de al menos 55 columnas. Ocupan 54 columnas y 20 filas. CMD los muestra directamente desde Clink. Los atajos admiten argumentos de Git.

## Volver atrás

En %LOCALAPPDATA%\LainTerminal\backup se guardan settings.json y los perfiles que ya existían. Para conservar ediciones posteriores compara las copias antes de restaurar. Quita la línea que carga LainTerminal\shell.ps1 de cada perfil de PowerShell y elimina el valor AutoRun de HKCU\Software\Microsoft\Command Processor solo si apunta a LainTerminal\inicio.cmd. Restaura settings.json en la carpeta de configuración de Windows Terminal. La fuente puede conservarse.

## Fuente
Wired Pixel deriva de [Monocraft Nerd Fonts 4.2.1](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1). Incluye los separadores Powerline y un juego de caracteres braille añadido para los retratos. Licencia SIL OFL 1.1 en OFL.txt.

