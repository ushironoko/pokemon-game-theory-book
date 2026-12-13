// ブラウザ内で MoonBit をコンパイル・実行するランナー(public/moonplay/)と、
// 数式の表示に使う KaTeX の CSS とフォント(public/katex/)を用意する。
// どちらも生成物なので git では追跡しない。
import { cpSync, mkdirSync, rmSync } from 'node:fs';

const root = new URL('..', import.meta.url).pathname;
const out = `${root}public/moonplay`;
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });

const monacoStub = {
  name: 'monaco-stub',
  setup(build) {
    build.onResolve({ filter: /^monaco-editor-core$/ }, () => ({
      path: `${root}src/moonplay/monaco-stub.js`,
    }));
  },
};

const result = await Bun.build({
  entrypoints: [`${root}src/moonplay/runner.js`],
  outdir: out,
  target: 'browser',
  format: 'esm',
  minify: true,
  plugins: [monacoStub],
});
if (!result.success) {
  console.error(result.logs);
  process.exit(1);
}
cpSync(`${root}node_modules/@moonbit/moonpad-monaco/dist/onig.wasm`, `${out}/onig.wasm`);

const katexOut = `${root}public/katex`;
rmSync(katexOut, { recursive: true, force: true });
mkdirSync(katexOut, { recursive: true });
cpSync(`${root}node_modules/katex/dist/katex.min.css`, `${katexOut}/katex.min.css`);
cpSync(`${root}node_modules/katex/dist/fonts`, `${katexOut}/fonts`, { recursive: true });

const size = result.outputs.reduce((s, o) => s + o.size, 0);
console.log(`[build-moonplay] runner ${(size / 1024 / 1024).toFixed(1)} MiB, katex assets copied`);
