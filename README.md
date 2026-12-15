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

Si ya has iniciado sesión, omite el primer comando. Cierra y abre Windows Terminal. Si la fuente tarda en aparecer, cierra la sesión de Windows y vuelve a entrar. El instalador descarga [Monocraft](https://github.com/IdreesInc/Monocraft/releases/tag/v4.2.1) si falta y verifica su SHA-256. Requiere que PowerShell permita ejecutar perfiles locales y que settings.json sea JSON válido sin comentarios.

## Atajos

| Comando | Acción |
| --- | --- |
| gs | Estado corto y rama |
| gd | Diferencias sin preparar |
| gb | Lista de ramas |
| glog | Historial gráfico de 15 commits |
| ruta | Directorio actual |
| ayudaGit | Recordatorio de atajos |

PowerShell muestra la rama en el indicador. En CMD escribe gs. Los atajos admiten argumentos de Git.

## Volver atrás

En %LOCALAPPDATA%\LainTerminal\backup se guardan settings.json y los perfiles que ya existían. Para conservar ediciones posteriores compara las copias antes de restaurar. Quita la línea que carga LainTerminal\shell.ps1 de cada perfil de PowerShell y elimina el valor AutoRun de HKCU\Software\Microsoft\Command Processor solo si apunta a LainTerminal\inicio.cmd. Restaura settings.json en la carpeta de configuración de Windows Terminal. La fuente puede conservarse.
