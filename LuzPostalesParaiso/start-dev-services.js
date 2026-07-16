const { spawn } = require('child_process');
const fs = require('fs');
const path = require('path');

const root = __dirname;
const backendEnvPath = path.join(root, 'backend', '.env');

function parseEnvFile(filePath) {
  if (!fs.existsSync(filePath)) {
    throw new Error(`No existe ${filePath}. Crea backend/.env con la DATABASE_URL de Supabase.`);
  }

  return fs
    .readFileSync(filePath, 'utf8')
    .split(/\r?\n/)
    .reduce((acc, line) => {
      const trimmed = line.trim();
      if (!trimmed || trimmed.startsWith('#')) return acc;

      const separatorIndex = trimmed.indexOf('=');
      if (separatorIndex === -1) return acc;

      const key = trimmed.slice(0, separatorIndex).trim();
      const value = trimmed.slice(separatorIndex + 1).trim();
      acc[key] = value;
      return acc;
    }, {});
}

const backendEnv = parseEnvFile(backendEnvPath);
const databaseUrl = backendEnv.DATABASE_URL || '';
const usePostgres = String(backendEnv.USE_POSTGRES || '').toLowerCase();

if (usePostgres !== 'true' || !databaseUrl.startsWith('postgresql://')) {
  throw new Error(
    'El arranque local requiere Supabase: configura USE_POSTGRES=true y DATABASE_URL=postgresql://... en backend/.env'
  );
}

function launch(name, command, args, cwd, logFile, extraEnv = {}) {
  const out = fs.openSync(path.join(root, logFile), 'a');
  const child = spawn(command, args, {
    cwd: path.join(root, cwd),
    detached: true,
    env: { ...process.env, ...extraEnv },
    stdio: ['ignore', out, out],
    windowsHide: true,
  });
  child.unref();
  console.log(`${name} PID=${child.pid}`);
}

launch(
  'backend',
  'C:\\Users\\cristian.quiza\\AppData\\Local\\Programs\\Python\\Python312\\python.exe',
  ['-m', 'uvicorn', 'app.main:app', '--host', '127.0.0.1', '--port', '8060'],
  'backend',
  'backend-dev.log',
  backendEnv
);

launch(
  'frontend',
  'cmd.exe',
  ['/c', 'npm.cmd', 'run', 'dev', '--', '--host', '127.0.0.1', '--port', '8001'],
  'frontend',
  'frontend-dev.log'
);
