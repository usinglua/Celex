import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const source = fs.readFileSync(path.join(root, 'Celex.lua'), 'utf8').replace(/\r\n/g, '\n');
const start = source.indexOf('local Settings, Celex,');
const end = source.indexOf('}, {\n    Connections', start);
const uiStart = source.indexOf('-- CELEX MOBILE UI BEGIN');
const uiEnd = source.indexOf('-- CELEX MOBILE UI END', uiStart);
if ([start, end, uiStart, uiEnd].some(index => index < 0)) throw new Error('Source markers missing');
const config = source.slice(start, end).replace(/^local Settings[^=]+=/, 'local Settings =') + '}\n';
const actionsStart = source.indexOf('-- CELEX MOBILE ACTIONS BEGIN');
const actionsEnd = source.indexOf('-- CELEX MOBILE ACTIONS END', actionsStart);
const inputStart = source.indexOf('            function Celex:InputLoop(textbox, action)');
const inputEnd = source.indexOf('\n        end)()', inputStart);
if ([actionsStart, actionsEnd, inputStart, inputEnd].some(index => index < 0)) throw new Error('Action source markers missing');
const actions = source.slice(actionsStart, actionsEnd) + '\n' + source.slice(inputStart, inputEnd);
const spec = fs.readFileSync(path.join(root, 'tests', 'ui.spec.luau'), 'utf8');
const [mocks, tests] = spec.split('-- INSERT IMPLEMENTATION HERE');
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'celex-ui-'));
try {
  fs.writeFileSync(path.join(temp, 'spec.luau'), mocks + '\n' + config +
    '\nlocal environment = {Celex = Settings}\nlocal function getgenv() return environment end\n' +
    source.slice(uiStart, uiEnd) + '\n' + actions + '\n' + tests);
  const result = spawnSync(process.argv[2] || 'luau', ['spec.luau'], { cwd: temp, encoding: 'utf8' });
  if (result.error) throw result.error;
  process.stdout.write(result.stdout);
  process.stderr.write(result.stderr);
  process.exitCode = result.status ?? 1;
} finally {
  fs.rmSync(temp, { recursive: true, force: true });
}
