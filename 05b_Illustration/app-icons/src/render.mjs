// Render SVGs to PNG with resvg (no browser). Usage: node render.mjs <outDir> <width> <svg...>
import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url));
const require = createRequire(path.resolve(here, '../../../tools/package.json'));
const { Resvg } = require('@resvg/resvg-js');
const [outDir, width, ...files] = process.argv.slice(2);
fs.mkdirSync(outDir, { recursive: true });
for (const f of files) {
  const png = new Resvg(fs.readFileSync(f), { fitTo: { mode: 'width', value: +width } }).render().asPng();
  fs.writeFileSync(path.join(outDir, path.basename(f, '.svg') + '.png'), png);
}
console.log('rendered', files.length, 'at', width);
