// moonpad-monaco は monaco-editor-core を import するが、本書は runSingleFile だけを使う。
// エディタ機能(言語登録・マーカー・装飾)を呼ぶ箇所に無害な値を返す代替モジュール。
const disposable = () => ({ dispose() {} });
export const languages = {
  register: disposable,
  setLanguageConfiguration: disposable,
  registerTokensProviderFactory: disposable,
  IndentAction: { None: 0 },
};
export const editor = {
  defineTheme: disposable,
  setModelMarkers: disposable,
  registerCommand: disposable,
  getModels: () => [],
  getModel: () => null,
  InjectedTextCursorStops: { None: 0 },
};
export const Uri = { parse: (s) => ({ toString: () => s }) };
export class Range {
  constructor(startLine, startCol, endLine, endCol) {
    Object.assign(this, { startLine, startCol, endLine, endCol });
  }
}
export const MarkerSeverity = { Error: 8, Warning: 4, Info: 2 };
