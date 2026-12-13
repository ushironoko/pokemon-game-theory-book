import { init } from '@moonbit/moonpad-monaco';

let api;
export function runMoonBit(code) {
  api ??= init({ onigWasmUrl: new URL('./onig.wasm', import.meta.url).href });
  return api.runSingleFile({ code, filename: 'main.mbt' });
}
