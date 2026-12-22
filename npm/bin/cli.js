#!/usr/bin/env node
'use strict';

const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const VERSION = require('../package.json').version;
const APP_NAME = 'MenuDeck.app';
const ASSET_ZIP = path.join(__dirname, '..', 'assets', `MenuDeck-${VERSION}.zip`);

function usage() {
  console.log(`menudeck ${VERSION} — install the MenuDeck macOS app

Usage:
  npx menudeck [install] [options]   Install MenuDeck.app (default: /Applications)
  npx menudeck uninstall [--dir d]   Remove MenuDeck.app from the target folder

Options:
  --dir <dir>   Install directory (default: /Applications, falls back to ~/Applications)
  --force       Replace an existing MenuDeck.app
  --no-open     Do not launch MenuDeck after installing
  -v, --version Show version
  -h, --help    Show this help`);
}

function parseArgs(argv) {
  const opts = { command: 'install', dir: null, force: false, open: true, help: false, version: false };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === 'install' || arg === 'uninstall') opts.command = arg;
    else if (arg === '--force' || arg === '-f') opts.force = true;
    else if (arg === '--no-open') opts.open = false;
    else if (arg === '--help' || arg === '-h') opts.help = true;
    else if (arg === '--version' || arg === '-v') opts.version = true;
    else if (arg === '--dir' || arg === '-d') {
      if (!argv[i + 1]) fail('--dir needs a path');
      opts.dir = argv[++i];
    } else if (arg.startsWith('--dir=')) opts.dir = arg.slice('--dir='.length);
    else fail(`unknown argument: ${arg}`);
  }
  return opts;
}

function fail(message) {
  console.error(`menudeck: ${message}`);
  process.exit(1);
}

function run(cmd, args, options = {}) {
  const res = spawnSync(cmd, args, { stdio: 'inherit', ...options });
  if (res.error) fail(`${cmd} failed: ${res.error.message}`);
  return res.status ?? 0;
}

function defaultDir() {
  const applications = '/Applications';
  try {
    fs.accessSync(applications, fs.constants.W_OK);
    return applications;
  } catch {
    return path.join(os.homedir(), 'Applications');
  }
}

function ensureDarwin() {
  if (process.platform !== 'darwin') fail('MenuDeck is a macOS app (macOS 13+).');
}

function install(opts) {
  ensureDarwin();
  if (!fs.existsSync(ASSET_ZIP)) fail(`bundled app archive missing: ${ASSET_ZIP}`);

  const dir = path.resolve(opts.dir || defaultDir());
  const target = path.join(dir, APP_NAME);

  if (fs.existsSync(target) && !opts.force) {
    console.log(`MenuDeck is already installed at ${target}`);
    console.log('Use --force to replace it.');
    if (opts.open) openApp(target);
    return;
  }

  fs.mkdirSync(dir, { recursive: true });
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'menudeck-'));
  try {
    if (run('ditto', ['-x', '-k', ASSET_ZIP, tmp]) !== 0) fail('failed to extract the app archive');
    const extracted = path.join(tmp, APP_NAME);
    if (!fs.existsSync(extracted)) fail(`archive did not contain ${APP_NAME}`);

    fs.rmSync(target, { recursive: true, force: true });
    if (run('ditto', [extracted, target]) !== 0) {
      fail(`failed to copy MenuDeck.app to ${target} (try sudo, or --dir ~/Applications)`);
    }
    spawnSync('xattr', ['-dr', 'com.apple.quarantine', target], { stdio: 'ignore' });
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }

  console.log(`Installed MenuDeck ${VERSION} to ${target}`);
  if (opts.open) openApp(target);
}

function openApp(target) {
  const res = spawnSync('open', [target], { stdio: 'ignore' });
  if (res.status !== 0) console.error(`menudeck: could not open ${target}; open it from Finder.`);
}

function uninstall(opts) {
  ensureDarwin();
  const dir = path.resolve(opts.dir || '/Applications');
  const target = path.join(dir, APP_NAME);
  if (!fs.existsSync(target)) {
    console.log(`MenuDeck is not installed at ${target}`);
    return;
  }
  try {
    fs.rmSync(target, { recursive: true, force: true });
  } catch {
    fail(`failed to remove ${target} (quit MenuDeck first, or try sudo)`);
  }
  console.log(`Removed ${target}`);
}

const opts = parseArgs(process.argv.slice(2));
if (opts.help) usage();
else if (opts.version) console.log(VERSION);
else if (opts.command === 'uninstall') uninstall(opts);
else install(opts);
