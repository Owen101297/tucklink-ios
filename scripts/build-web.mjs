import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdir, readdir, readFile, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { build } from 'esbuild';

const root = fileURLToPath(new URL('../', import.meta.url));
const output = join(root, 'web-build');
const legacyPage = 'tucklink_estilo_apple_ios.html';
const require = createRequire(import.meta.url);
const files = new Map();

function fingerprint(content) {
  return createHash('sha256').update(content).digest('hex').slice(0, 16);
}

const styles = execFileSync(process.execPath, [
  require.resolve('tailwindcss/lib/cli.js'),
  '--content', legacyPage, '--minify',
], { cwd: root });
const { outputFiles: [motion] } = await build({
  absWorkingDir: root,
  stdin: { contents: "export { animate, stagger } from 'motion';", resolveDir: root },
  bundle: true,
  format: 'esm',
  minify: true,
  write: false,
});

function addAsset(filename, content) {
  files.set(filename, content);
  return `./${filename}?v=${fingerprint(content)}`;
}

const stylesURL = addAsset('app.css', styles);
const motionURL = addAsset('motion.js', motion.contents);
const updatesURL = addAsset('pwa-updates.js', await readFile(join(root, 'pwa-updates.js')));
const html = (await readFile(join(root, legacyPage), 'utf8'))
  .replace('./app.css', stylesURL)
  .replace('./motion.js', motionURL)
  .replace('./pwa-updates.js', updatesURL);
files.set('index.html', html);
files.set(legacyPage, html);
files.set('manifest.json', await readFile(join(root, 'manifest.json')));

for (const folder of ['icons', 'splash']) {
  for (const filename of (await readdir(join(root, folder))).sort()) {
    if (!filename.endsWith('.png')) continue;
    const path = `${folder}/${filename}`;
    files.set(path, await readFile(join(root, path)));
  }
}

const shell = [
  './index.html', `./${legacyPage}`, './manifest.json', stylesURL, motionURL, updatesURL,
  ...Array.from(files.keys()).filter((path) => path.startsWith('icons/')).map((path) => `./${path}`),
];
const worker = await readFile(join(root, 'sw.js'), 'utf8');
const revision = fingerprint(JSON.stringify([
  worker,
  Array.from(files, ([path, content]) => [path, fingerprint(content)]),
]));
const versionedHTML = html.replace('content="__REVISION__"', `content="${revision}"`);
files.set('index.html', versionedHTML);
files.set(legacyPage, versionedHTML);
files.set('sw.js', worker
  .replace("'__REVISION__'", JSON.stringify(revision))
  .replace("['__APP_SHELL__']", JSON.stringify(shell, null, 2)));

for (const folder of ['', 'icons', 'splash']) {
  await mkdir(join(output, folder), { recursive: true });
}
await Promise.all(Array.from(files, ([path, content]) => writeFile(join(output, path), content)));
