// Regenera los documentos de arte y las vistas previas a partir de assets_src/lpc/.
// uso: node tools/arte/generar.js   (cómo reconstruir assets_src/: docs/arte-fuentes.md)
const { execFileSync } = require('child_process');
const fs = require('fs'), os = require('os'), path = require('path');
const root = path.resolve(__dirname, '..', '..');
const L = path.join(root, 'assets_src/lpc'), G = path.join(L, 'generator'), PREV = path.join(L, '_previews');
if (!fs.existsSync(path.join(G, 'CREDITS.csv'))) { console.error('Falta assets_src/lpc/generator. Ver docs/arte-fuentes.md'); process.exit(1); }
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'underlight-arte-'));
const t = n => path.join(tmp, n);
const run = (script, args, opts = {}) => execFileSync(process.execPath, [path.join(__dirname, script), ...args], { stdio: 'inherit', ...opts });
const quiet = { stdio: ['ignore', 'ignore', 'inherit'] };

run('analyze.js', [G, t('defs.json')], quiet);
run('summary.js', [t('defs.json'), G, t('defs2.json')], quiet);
run('audit.js', [G, t('audit.json')], quiet);
const commit = execFileSync('git', ['-C', G, 'rev-parse', '--short=9', 'HEAD']).toString().trim();
run('gen.js', [t('defs2.json'), G, path.join(root, 'docs/arte-catalogo-lpc.md'), commit], { env: { ...process.env, AUDIT: t('audit.json') } });
run('registry.js', [t('audit.json'), path.join(root, 'docs/arte-licencias.csv')]);
fs.mkdirSync(PREV, { recursive: true });
run('compose.js', [G, PREV]);
run('sheets.js', [L], quiet);
run('draft.js', [L]);
run('verify.js', [root]);
fs.rmSync(tmp, { recursive: true, force: true });
