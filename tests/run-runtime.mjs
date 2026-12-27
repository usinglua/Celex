import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const source = fs.readFileSync(path.join(root, 'Celex.lua'), 'utf8').replace(/\r\n/g, '\n');
function between(start, end) {
  const a = source.indexOf(start), b = source.indexOf(end, a + start.length);
  if (a < 0 || b < 0) throw new Error(`Missing source markers: ${start}`);
  return source.slice(a, b);
}
const config = between('local Settings, Celex,', '}, {\n    Connections')
  .replace(/^local Settings[^=]+=/, 'local Settings =') + '}\n';
const common = fs.readFileSync(path.join(root, 'tests/ui.spec.luau'), 'utf8').split('-- INSERT IMPLEMENTATION HERE')[0];
const [mocks, tests] = fs.readFileSync(path.join(root, 'tests/runtime.spec.luau'), 'utf8').split('-- INSERT IMPLEMENTATION HERE');
const functions = [
  between('-- CELEX RUNTIME BEGIN', '-- CELEX RUNTIME END'),
  between('        function Celex:TableToString(', '        function Celex:ThreadFunction('),
  between('        function Celex:GetBodyParts(', '        function Celex:ClientAlive('),
  between('            function SetRenderProperty(', '            function Visuals:UpdateFieldOfView('),
  between('            function Celex:GetHitPosition(', '            function Celex:AimAssist('),
  between('            function Celex:GetClosestPartToTarget(', '            function Celex:GetHitPosition('),
  between('            function Celex:CharacterAddedEvent(', '            function Celex:MainLoop('),
  between('            function Celex:CharacterEvent(', '            function Celex:GetVelocity('),
].join('\n');
const assistStart = source.indexOf('            function Celex:AimAssist(');
const assistEnd = source.indexOf('\n        end)()', assistStart);
if (assistStart < 0 || assistEnd < 0) throw new Error('Missing Assist markers');
const temp = fs.mkdtempSync(path.join(os.tmpdir(), 'celex-runtime-'));
try {
  fs.writeFileSync(path.join(temp, 'spec.luau'), common + '\n' + mocks + '\n' + config +
    '\nlocal environment={Celex=Settings}\nlocal function getgenv() return environment end\n' + functions +
    source.slice(assistStart, assistEnd) + '\n' + tests);
  const result = spawnSync(process.argv[2] || 'luau', ['spec.luau'], { cwd: temp, encoding: 'utf8' });
  if (result.error) throw result.error;
  process.stdout.write(result.stdout);
  process.stderr.write(result.stderr);
  process.exitCode = result.status ?? 1;
} finally {
  fs.rmSync(temp, { recursive: true, force: true });
}
