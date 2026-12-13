// <MoonPlay> の実行ウィジェット。preprocess-docs.mjs が出力した目印
// (.moon-play[data-snippet]) と直後のコードブロックを1つの箱にまとめ、
// 「実行」でブラウザ内の MoonBit コンパイラ(/moonplay/runner.js)を読み込んで実行する。
// コンパイラは約18MiBあるため、最初に「実行」を押したときにだけ読み込む。
(() => {
  const RUNNER = '/moonplay/runner.js';
  const TIMEOUT_MS = 30000;
  let runnerPromise;

  const loadRunner = () => {
    runnerPromise ??= import(RUNNER).catch((err) => {
      runnerPromise = undefined;
      throw err;
    });
    return runnerPromise;
  };

  const el = (tag, cls, text) => {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text !== undefined) e.textContent = text;
    return e;
  };

  const withTimeout = (promise) =>
    Promise.race([
      promise,
      new Promise((_, reject) =>
        setTimeout(() => reject(new Error('timeout')), TIMEOUT_MS)
      ),
    ]);

  const formatDiagnostics = (diagnostics) =>
    (diagnostics ?? [])
      .map((d) => {
        const at = d.start ? `${d.start.line}行${d.start.col}列: ` : '';
        const level = d.level === 'error' ? 'エラー' : d.level === 'warning' ? '警告' : '情報';
        return `[${level}] ${at}${d.message}`;
      })
      .join('\n');

  function setup(marker) {
    const block = marker.nextElementSibling;
    if (!block || marker.dataset.ready) return;
    marker.dataset.ready = '1';
    const pre = block.matches('pre') ? block : block.querySelector('pre');
    if (!pre) return;
    const original = pre.textContent.replace(/\n$/, '');

    const body = el('div', 'moon-play__body');
    marker.append(body);
    body.append(block);

    const bar = el('div', 'moon-play__bar');
    const runBtn = el('button', 'moon-play__btn moon-play__btn--run', '▶ 実行');
    const editBtn = el('button', 'moon-play__btn', '編集');
    const resetBtn = el('button', 'moon-play__btn', '元に戻す');
    const status = el('span', 'moon-play__status');
    runBtn.type = editBtn.type = resetBtn.type = 'button';
    resetBtn.hidden = true;
    bar.append(runBtn, editBtn, resetBtn, status);
    marker.append(bar);

    const out = el('pre', 'moon-play__out');
    out.hidden = true;
    marker.append(out);

    let editor = null;
    const currentCode = () => (editor ? editor.value : original);
    const fit = () => {
      editor.style.height = 'auto';
      editor.style.height = `${editor.scrollHeight + 2}px`;
    };

    editBtn.addEventListener('click', () => {
      if (editor) return;
      editor = el('textarea', 'moon-play__editor');
      editor.spellcheck = false;
      editor.value = original;
      editor.setAttribute('aria-label', 'MoonBit のコード');
      block.hidden = true;
      body.append(editor);
      fit();
      editor.addEventListener('input', fit);
      editor.addEventListener('keydown', (e) => {
        if (e.key === 'Tab') {
          e.preventDefault();
          const { selectionStart: s, selectionEnd: t } = editor;
          editor.setRangeText('  ', s, t, 'end');
          fit();
        }
        if (e.key === 'Enter' && (e.metaKey || e.ctrlKey)) {
          e.preventDefault();
          runBtn.click();
        }
      });
      editor.focus();
      editBtn.hidden = true;
      resetBtn.hidden = false;
    });

    resetBtn.addEventListener('click', () => {
      if (!editor) return;
      editor.remove();
      editor = null;
      block.hidden = false;
      editBtn.hidden = false;
      resetBtn.hidden = true;
    });

    runBtn.addEventListener('click', async () => {
      runBtn.disabled = true;
      out.hidden = false;
      out.classList.remove('moon-play__out--error');
      const first = !runnerPromise;
      status.textContent = first ? 'コンパイラを読み込んでいます' : 'コンパイルして実行しています';
      out.textContent = '';
      const t0 = performance.now();
      try {
        const { runMoonBit } = await loadRunner();
        status.textContent = 'コンパイルして実行しています';
        const r = await withTimeout(runMoonBit(currentCode()));
        const ms = Math.round(performance.now() - t0);
        if (r.kind === 'success') {
          const warn = formatDiagnostics(r.diagnostics);
          out.textContent = (warn ? `${warn}\n\n` : '') + (r.output || '(出力なし)');
          status.textContent = `完了 (${ms} ms)`;
        } else {
          out.classList.add('moon-play__out--error');
          out.textContent = formatDiagnostics(r.diagnostics) || r.message;
          status.textContent = r.stage === 'runtime' ? '実行時エラー' : 'コンパイルエラー';
        }
      } catch (err) {
        out.classList.add('moon-play__out--error');
        out.textContent =
          err && err.message === 'timeout'
            ? `${TIMEOUT_MS / 1000}秒以内に終了しませんでした。ページを再読み込みしてください。`
            : `実行環境を読み込めませんでした: ${err && err.message ? err.message : err}`;
        status.textContent = '失敗';
      } finally {
        runBtn.disabled = false;
      }
    });
  }

  const init = () => {
    for (const marker of document.querySelectorAll('.moon-play[data-snippet]')) setup(marker);
  };
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
