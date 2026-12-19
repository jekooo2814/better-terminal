#!/usr/bin/env node
'use strict';

const path = require('path');
const fs = require('fs');
const os = require('os');
const { spawnSync } = require('child_process');
const pkg = require('../package.json');

const pkgRoot = path.resolve(__dirname, '..');
const args = process.argv.slice(2);
const isWin = process.platform === 'win32';

function fail(message, code) {
  console.error(message);
  process.exit(code || 1);
}

function localAppData() {
  return process.env.LOCALAPPDATA || path.join(os.homedir(), 'AppData', 'Local');
}

function installRoot() {
  return path.join(localAppData(), 'BetterTerminal');
}

function installedScriptOrNull(name) {
  const file = path.join(installRoot(), name);
  return fs.existsSync(file) ? file : null;
}

function installedScript(name) {
  const file = installedScriptOrNull(name);
  if (!file) {
    fail('Better Terminal is not installed yet. Run: npx better-terminal-cli');
  }
  return file;
}

function runPowerShell(script, scriptArgs) {
  if (!isWin) {
    fail('Better Terminal currently supports Windows Terminal, PowerShell, Command Prompt and WezTerm on Windows.');
  }
  if (!fs.existsSync(script)) {
    fail('Script not found: ' + script);
  }

  const psArgs = ['-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', script].concat(scriptArgs || []);
  let result = spawnSync('powershell.exe', psArgs, { stdio: 'inherit' });
  if (result.error && result.error.code === 'ENOENT') {
    result = spawnSync('pwsh.exe', psArgs, { stdio: 'inherit' });
  }
  if (result.error) {
    fail('Could not start PowerShell: ' + result.error.message);
  }
  process.exit(result.status === null ? 1 : result.status);
}

function showHelp() {
  console.log(`better-terminal ${pkg.version}

Usage:
  npx better-terminal-cli                 Open selector menu (installs if missing)
  npx better-terminal-cli install         Install or update Better Terminal
  npx better-terminal-cli menu            Open the control center selector
  npx better-terminal-cli theme [name]    Open theme picker or switch by name
  npx better-terminal-cli theme -List     List themes
  npx better-terminal-cli customize       Open the personalization menu
  npx better-terminal-cli show            Print the active config
  npx better-terminal-cli reset           Reset settings to defaults
  npx better-terminal-cli art <file|url>  Set custom ASCII/ANSI/image welcome media
  npx better-terminal-cli stats            Edit welcome system stats
  npx better-terminal-cli widgets          Weather and custom command widgets
  npx better-terminal-cli omp              Oh My Posh prompt settings
  npx better-terminal-cli font <file|url> Install a custom font
  npx better-terminal-cli wallpaper <file> Set custom background image
  npx better-terminal-cli doctor          Show install and config locations
  npx better-terminal-cli --version       Show version

The installer sets up Windows Terminal, PowerShell, Command Prompt (Clink) and WezTerm.
Config and backups live in %LOCALAPPDATA%\\BetterTerminal.
`);
}

function showDoctor() {
  const root = installRoot();
  const wezConfig = path.join(os.homedir(), '.config', 'wezterm', 'wezterm.lua');
  const rows = [
    ['Install folder', root],
    ['Config file', path.join(root, 'config.json')],
    ['WezTerm theme', path.join(root, 'wezterm-theme.lua')],
    ['WezTerm config', wezConfig],
  ];
  console.log('Better Terminal ' + pkg.version);
  for (const row of rows) {
    console.log('  ' + row[0].padEnd(16) + ' ' + row[1] + (fs.existsSync(row[1]) ? '  [ok]' : '  [missing]'));
  }
}

function setFileOption(script, flagName, value, label) {
  if (!value) {
    fail('Usage: npx better-terminal-cli ' + label + ' <file>');
  }
  const absolute = path.resolve(process.cwd(), value);
  if (!fs.existsSync(absolute) || !fs.statSync(absolute).isFile()) {
    fail('File not found: ' + absolute);
  }
  runPowerShell(installedScript('customize.ps1'), [flagName, absolute]);
}

if (!args.length) {
  const hub = installedScriptOrNull('better-terminal.ps1');
  if (hub && process.stdin.isTTY && process.stdout.isTTY) {
    runPowerShell(hub, []);
  }
  runPowerShell(path.join(pkgRoot, 'install.ps1'), []);
}

let command = args[0].toLowerCase();

if (command === '--help' || command === '-h' || command === 'help') {
  showHelp();
  process.exit(0);
}
if (command === '--version' || command === '-v' || command === 'version') {
  console.log(pkg.version);
  process.exit(0);
}

switch (command) {
  case 'install':
  case 'update':
    runPowerShell(path.join(pkgRoot, 'install.ps1'), args.slice(1));
    break;

  case 'menu':
  case 'selector':
  case 'hub':
    runPowerShell(installedScript('better-terminal.ps1'), args.slice(1));
    break;

  case 'theme': {
    const rest = args.slice(1);
    if (rest.length === 1 && !rest[0].startsWith('-')) {
      runPowerShell(installedScript('theme.ps1'), ['-Name', rest[0]]);
    } else {
      runPowerShell(installedScript('theme.ps1'), rest);
    }
    break;
  }

  case 'customize':
  case 'tcustomice':
    runPowerShell(installedScript('customize.ps1'), args.slice(1));
    break;

  case 'show':
  case 'config':
    runPowerShell(installedScript('customize.ps1'), ['-Show']);
    break;

  case 'reset':
    runPowerShell(installedScript('customize.ps1'), ['-Reset']);
    break;

  case 'art':
    if (!args[1]) {
      fail('Usage: npx better-terminal-cli art <file|url>');
    }
    if (/^https?:\/\//i.test(args[1])) {
      runPowerShell(installedScript('customize.ps1'), ['-ArtFile', args[1]]);
    } else {
      setFileOption(installedScript('customize.ps1'), '-ArtFile', args[1], 'art');
    }
    break;

  case 'stats':
    runPowerShell(installedScript('welcome-stats.ps1'), args.slice(1));
    break;

  case 'widgets':
    runPowerShell(installedScript('widgets.ps1'), args.slice(1));
    break;

  case 'omp':
  case 'oh-my-posh':
    runPowerShell(installedScript('omp-settings.ps1'), args.slice(1));
    break;

  case 'font':
    if (!args[1]) {
      fail('Usage: npx better-terminal-cli font <file|url>');
    }
    if (/^https?:\/\//i.test(args[1])) {
      runPowerShell(installedScript('customize.ps1'), ['-FontSource', args[1]]);
    } else {
      const absoluteFont = path.resolve(process.cwd(), args[1]);
      if (!fs.existsSync(absoluteFont) || !fs.statSync(absoluteFont).isFile()) {
        fail('File not found: ' + absoluteFont);
      }
      runPowerShell(installedScript('customize.ps1'), ['-FontSource', absoluteFont]);
    }
    break;

  case 'wallpaper':
    setFileOption(installedScript('customize.ps1'), '-WallpaperFile', args[1], 'wallpaper');
    break;

  case 'doctor':
    showDoctor();
    process.exit(0);
    break;

  default:
    console.error('Unknown command: ' + args[0] + '\n');
    showHelp();
    process.exit(1);
}
