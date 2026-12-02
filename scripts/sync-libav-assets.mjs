import { copyFile, mkdir, readdir, rm } from 'node:fs/promises';
import { join } from 'node:path';
import LibAV from '@libav.js/variant-webcodecs';

const root = process.cwd();
const packageRoot = join(root, 'node_modules/@libav.js/variant-webcodecs');
const source = join(packageRoot, 'dist');
const target = join(root, 'public/libav');
const bridge = join(root, 'node_modules/libavjs-webcodecs-bridge/dist/libavjs-webcodecs-bridge.mjs');

// The worker always uses the ESM, non-threaded WebAssembly target. Keeping this
// list explicit avoids publishing asm.js and pthread artifacts the demo cannot
// load.
const assets = [
  'libav-webcodecs.mjs',
  `libav-${LibAV.VER}-webcodecs.wasm.mjs`,
  `libav-${LibAV.VER}-webcodecs.wasm.wasm`,
];

await mkdir(target, { recursive: true });
await Promise.all([
  ...assets.map((file) => copyFile(join(source, file), join(target, file))),
  copyFile(bridge, join(target, 'libavjs-webcodecs-bridge.mjs')),
]);

const previousAssets = (await readdir(target)).filter(
  (file) => /^libav-[\d.]+-webcodecs\.wasm\.(mjs|wasm)$/.test(file) && !assets.includes(file),
);
await Promise.all(previousAssets.map((file) => rm(join(target, file), { force: true })));
