(() => {
  'use strict';

  // ---- 定数 -------------------------------------------------------------

  const STORAGE_KEY = 'budget-management-proto';
  const MIN_DATE = '2000-01-01';
  const MAX_DATE = '2099-12-31';
  const MAX_AMOUNT = 9999999;
  const MAX_MEMO = 100;

  // 要件定義書 1-2 の固定カテゴリ（C-01）
  const CATEGORIES = [
    { id: 1, kind: 'expense', name: '食費', position: 1 },
    { id: 2, kind: 'expense', name: '日用品', position: 2 },
    { id: 3, kind: 'expense', name: '交通費', position: 3 },
    { id: 4, kind: 'expense', name: '住居費', position: 4 },
    { id: 5, kind: 'expense', name: '水道光熱費', position: 5 },
    { id: 6, kind: 'expense', name: '通信費', position: 6 },
    { id: 7, kind: 'expense', name: '娯楽費', position: 7 },
    { id: 8, kind: 'expense', name: '医療費', position: 8 },
    { id: 9, kind: 'expense', name: 'その他', position: 9 },
    { id: 10, kind: 'income', name: '給与', position: 1 },
    { id: 11, kind: 'income', name: '賞与', position: 2 },
    { id: 12, kind: 'income', name: '副収入', position: 3 },
    { id: 13, kind: 'income', name: 'その他', position: 4 },
  ];
  const KIND_LABEL = { income: '収入', expense: '支出' };
  const PIE_COLORS = ['#2563eb', '#f59e0b', '#10b981', '#ef4444', '#8b5cf6', '#06b6d4', '#ec4899', '#84cc16', '#64748b'];

  // 機能要件 2-1 のエラーメッセージ
  const MSG = {
    dateRequired: '日付を入力してください',
    dateInvalid: '日付が正しくありません',
    kindRequired: '収支区分を選択してください',
    categoryRequired: 'カテゴリを選択してください',
    categoryMismatch: '収支区分に合ったカテゴリを選択してください',
    amountRequired: '金額を入力してください',
    amountRange: '金額は 1〜9,999,999 円の整数で入力してください',
    memoLength: 'メモは 100 文字以内で入力してください',
    budgetAmount: '予算は 1〜9,999,999 円の整数で入力してください',
    entryNotFound: '明細が見つかりません',
    entryCreateFailed: '明細の登録に失敗しました',
    entryUpdateFailed: '明細の保存に失敗しました',
    budgetSaveFailed: '予算の保存に失敗しました',
    deleteFailed: '削除に失敗しました。もう一度お試しください',
    loadFailed: 'データの取得に失敗しました',
  };

  // ---- 小さな道具 -------------------------------------------------------

  const $ = (id) => document.getElementById(id);
  const pad = (n) => String(n).padStart(2, '0');
  const monthKey = (y, m) => `${y}-${pad(m)}`;
  const toISODate = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
  const formatDate = (iso) => iso.replaceAll('-', '/');
  const yen = (n) => (n < 0 ? '−' : '') + Math.abs(n).toLocaleString('ja-JP') + '円';
  const categoryById = (id) => CATEGORIES.find((c) => c.id === id);
  const charLength = (s) => Array.from(s).length;

  function shiftMonth(year, month, delta) {
    const d = new Date(year, month - 1 + delta, 1);
    return { year: d.getFullYear(), month: d.getMonth() + 1 };
  }

  function isRealDate(iso) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(iso)) return false;
    const [y, m, d] = iso.split('-').map(Number);
    const date = new Date(y, m - 1, d);
    return date.getFullYear() === y && date.getMonth() === m - 1 && date.getDate() === d;
  }

  // 要素を作る（ユーザーの入力は textContent で入れ、HTML として解釈させない）
  function el(tag, props = {}, ...children) {
    const node = document.createElement(tag);
    for (const [key, value] of Object.entries(props)) {
      if (value == null || value === false) continue;
      if (key === 'class') node.className = value;
      else if (key === 'text') node.textContent = value;
      else if (key.startsWith('on')) node.addEventListener(key.slice(2), value);
      else node.setAttribute(key, value === true ? '' : value);
    }
    for (const child of children.flat()) {
      if (child == null || child === false) continue;
      node.append(child instanceof Node ? child : document.createTextNode(String(child)));
    }
    return node;
  }

  function svg(tag, attrs = {}, tooltip) {
    const node = document.createElementNS('http://www.w3.org/2000/svg', tag);
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
    if (tooltip) {
      const title = document.createElementNS('http://www.w3.org/2000/svg', 'title');
      title.textContent = tooltip;
      node.append(title);
    }
    return node;
  }

  // ---- データ（localStorage） -------------------------------------------

  const emptyData = () => ({ entries: [], budgets: {}, nextId: 1 });

  // localStorage が使えない環境（埋め込み表示など）では、メモリ上だけで動かす
  const storageAvailable = (() => {
    try {
      const probe = `${STORAGE_KEY}-probe`;
      localStorage.setItem(probe, '1');
      localStorage.removeItem(probe);
      return true;
    } catch {
      return false;
    }
  })();

  function loadData() {
    if (!storageAvailable) {
      showBanner('このブラウザではデータを保存できないため、ページを閉じると入力した内容は消えます。');
      return emptyData();
    }
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return emptyData();
      const parsed = JSON.parse(raw);
      return {
        entries: Array.isArray(parsed.entries) ? parsed.entries : [],
        budgets: parsed.budgets && typeof parsed.budgets === 'object' ? parsed.budgets : {},
        nextId: Number(parsed.nextId) || 1,
      };
    } catch {
      showBanner(MSG.loadFailed);
      return emptyData();
    }
  }

  function saveData() {
    if (storageAvailable) localStorage.setItem(STORAGE_KEY, JSON.stringify(data));
  }

  // 保存に失敗したら、変更前の状態に戻してから例外を投げ直す
  function transaction(change) {
    const backup = JSON.stringify(data);
    try {
      change();
      saveData();
    } catch (error) {
      data = JSON.parse(backup);
      throw error;
    }
  }

  // ---- 集計（ER図 4 章） -------------------------------------------------

  function entriesOfMonth(year, month) {
    const key = monthKey(year, month);
    return data.entries.filter((e) => e.occurredOn.slice(0, 7) === key);
  }

  function totalsOf(entries) {
    let income = 0;
    let expense = 0;
    for (const e of entries) {
      if (e.kind === 'income') income += e.amount;
      else expense += e.amount;
    }
    return { income, expense, balance: income - expense };
  }

  function categoryTotalsOf(entries) {
    const sums = new Map();
    for (const e of entries) {
      if (e.kind !== 'expense') continue;
      sums.set(e.categoryId, (sums.get(e.categoryId) || 0) + e.amount);
    }
    const total = [...sums.values()].reduce((a, b) => a + b, 0);
    return [...sums.entries()]
      .map(([id, amount]) => ({ category: categoryById(id), amount, share: Math.round((amount / total) * 100) }))
      .sort((a, b) => b.amount - a.amount || a.category.id - b.category.id)
      .map((row, i) => ({ ...row, color: PIE_COLORS[i % PIE_COLORS.length] }));
  }

  // ---- 状態 -------------------------------------------------------------

  let data = emptyData();
  const now = new Date();
  let view = { year: now.getFullYear(), month: now.getMonth() + 1 };
  const budgetUi = { editing: false, draft: '', error: '' };
  let entryState = { mode: 'new', id: null, focusSelector: '#add-entry' };
  let confirmState = null;

  function showBanner(message) {
    const banner = $('error-banner');
    banner.textContent = message;
    banner.hidden = false;
  }

  function focusFirst(...selectors) {
    for (const selector of selectors) {
      const target = selector && document.querySelector(selector);
      if (target) { target.focus(); return; }
    }
  }

  // ---- 描画 -------------------------------------------------------------

  function render() {
    $('month-heading').textContent = `${view.year}年${view.month}月`;
    const entries = entriesOfMonth(view.year, view.month);
    const totals = totalsOf(entries);
    renderSummary(totals);
    renderBudget(totals.expense);
    renderEntries(entries);
    renderCategories(entries);
    renderTrend();
  }

  // 月次集計（M-01〜M-03）
  function renderSummary(t) {
    const card = (label, value, cls) =>
      el('div', { class: 'card' },
        el('div', { class: 'label', text: label }),
        el('div', { class: `value ${cls}`, text: value }));
    $('summary').replaceChildren(
      card('収入', yen(t.income), 'income'),
      card('支出', yen(t.expense), 'expense'),
      card('収支', yen(t.balance), t.balance < 0 ? 'expense' : ''),
    );
  }

  // 予算（B-01〜B-03）
  function renderBudget(expense) {
    const body = $('budget-body');
    const budget = data.budgets[monthKey(view.year, view.month)];

    if (budgetUi.editing) {
      const input = el('input', {
        type: 'number', id: 'budget-input', min: '1', max: String(MAX_AMOUNT), step: '1', inputmode: 'numeric',
        'aria-describedby': 'budget-error', 'aria-invalid': budgetUi.error ? 'true' : null,
      });
      input.value = budgetUi.draft;
      const error = el('div', { class: 'field-error', id: 'budget-error', role: 'alert', text: budgetUi.error });
      input.addEventListener('input', () => {
        budgetUi.draft = input.value;
        if (budgetUi.error && !validateBudget(input)) {
          budgetUi.error = '';
          error.textContent = '';
          input.removeAttribute('aria-invalid');
        }
      });
      input.addEventListener('keydown', (ev) => {
        if (ev.key === 'Escape') { ev.preventDefault(); cancelBudget(); }
      });
      const form = el('form', { class: 'budget-form', novalidate: true, onsubmit: (ev) => { ev.preventDefault(); saveBudget(input); } },
        el('label', { for: 'budget-input', class: 'muted', text: '予算' }),
        input, '円',
        el('button', { type: 'submit', class: 'primary', text: '保存' }),
        el('button', { type: 'button', text: 'キャンセル', onclick: cancelBudget }),
        error);
      body.replaceChildren(form);
      input.focus();
      return;
    }

    if (budget == null) {
      body.replaceChildren(el('div', { class: 'budget-unset' },
        el('p', { class: 'muted', text: '予算は未設定です' }),
        el('button', { type: 'button', id: 'budget-set', text: '予算を設定', onclick: () => startBudget(budget) })));
      return;
    }

    const rate = Math.floor((expense / budget) * 100);
    const over = expense > budget;
    const stat = (label, value, cls) =>
      el('div', {}, el('dt', { text: label }), el('dd', { class: cls || null, text: value }));
    body.replaceChildren(
      el('dl', { class: 'budget-stats' },
        stat('予算', yen(budget)),
        stat('支出', yen(expense), 'expense'),
        over ? stat('超過', `${yen(expense - budget)} 超過`, 'expense') : stat('残り', yen(budget - expense)),
        stat('消化率', `${rate}%`)),
      el('div', { class: `meter${over ? ' over' : ''}`, role: 'img', 'aria-label': `消化率 ${rate}%` },
        el('div', { style: `width: ${Math.min(rate, 100)}%` })),
      el('div', { class: 'actions' },
        el('button', { type: 'button', id: 'budget-change', text: '予算を変更', onclick: () => startBudget(budget) }),
        el('button', { type: 'button', id: 'budget-delete', text: '予算を削除', onclick: confirmBudgetDelete })));
  }

  // 明細一覧（E-01）
  function renderEntries(entries) {
    const body = $('entries-body');
    if (entries.length === 0) {
      body.replaceChildren(el('p', { class: 'empty', text: 'この月の明細はありません' }));
      return;
    }
    const sorted = [...entries].sort((a, b) => b.occurredOn.localeCompare(a.occurredOn) || b.createdAt - a.createdAt);
    const th = (text, cls) => el('th', { scope: 'col', class: cls || null, text });
    const rows = sorted.map((e) => {
      const category = categoryById(e.categoryId);
      const label = `${formatDate(e.occurredOn)} ${category.name} ${yen(e.amount)}`;
      return el('tr', {},
        el('td', { text: formatDate(e.occurredOn) }),
        el('td', { class: e.kind, text: KIND_LABEL[e.kind] }),
        el('td', { text: category.name }),
        el('td', { class: `num ${e.kind}`, text: yen(e.amount) }),
        el('td', { class: 'memo', title: e.memo || null, text: e.memo || '' }),
        el('td', { class: 'ops' },
          el('button', {
            type: 'button', class: 'small', 'data-action': 'edit', 'data-id': e.id, 'aria-label': `${label} を編集`,
            text: '編集', onclick: () => openEntryDialog('edit', e.id),
          }),
          ' ',
          el('button', {
            type: 'button', class: 'small', 'data-action': 'delete', 'data-id': e.id, 'aria-label': `${label} を削除`,
            text: '削除', onclick: () => confirmEntryDelete(e.id),
          })));
    });
    body.replaceChildren(el('table', {},
      el('caption', { class: 'sr-only', text: `${view.year}年${view.month}月の明細` }),
      el('thead', {}, el('tr', {}, th('日付'), th('収支区分'), th('カテゴリ'), th('金額', 'num'), th('メモ'), th('操作', 'num'))),
      el('tbody', {}, rows)));
  }

  // カテゴリ別集計（T-01 / G-01 / G-03）
  function renderCategories(entries) {
    const body = $('category-body');
    const rows = categoryTotalsOf(entries);
    if (rows.length === 0) {
      body.replaceChildren(el('p', { class: 'empty', text: 'この月の支出はありません' }));
      return;
    }
    const table = el('table', {},
      el('caption', { class: 'sr-only', text: 'カテゴリ別の支出' }),
      el('thead', {}, el('tr', {},
        el('th', { scope: 'col', text: 'カテゴリ' }),
        el('th', { scope: 'col', class: 'num', text: '金額' }),
        el('th', { scope: 'col', class: 'num', text: '割合' }))),
      el('tbody', {}, rows.map((r) => el('tr', {},
        el('td', {}, el('span', { class: 'swatch', style: `background: ${r.color}`, 'aria-hidden': 'true' }), r.category.name),
        el('td', { class: 'num', text: yen(r.amount) }),
        el('td', { class: 'num', text: `${r.share}%` })))));
    body.replaceChildren(el('div', { class: 'chart-layout' }, el('div', {}, pieChart(rows)), table));
  }

  function pieChart(rows) {
    const size = 240;
    const c = size / 2;
    const r = 110;
    const total = rows.reduce((sum, row) => sum + row.amount, 0);
    const chart = svg('svg', {
      viewBox: `0 0 ${size} ${size}`, width: size, height: size, role: 'img',
      'aria-label': 'カテゴリ別支出の円グラフ。数値は右の表を参照',
    });
    const tooltip = (row) => `${row.category.name}: ${yen(row.amount)}（${row.share}%）`;
    if (rows.length === 1) {
      chart.append(svg('circle', { cx: c, cy: c, r, fill: rows[0].color }, tooltip(rows[0])));
      return chart;
    }
    let angle = -Math.PI / 2;
    for (const row of rows) {
      const sweep = (row.amount / total) * Math.PI * 2;
      const end = angle + sweep;
      const x1 = c + r * Math.cos(angle);
      const y1 = c + r * Math.sin(angle);
      const x2 = c + r * Math.cos(end);
      const y2 = c + r * Math.sin(end);
      const large = sweep > Math.PI ? 1 : 0;
      chart.append(svg('path', {
        d: `M ${c} ${c} L ${x1} ${y1} A ${r} ${r} 0 ${large} 1 ${x2} ${y2} Z`,
        fill: row.color, stroke: '#fff', 'stroke-width': 2,
      }, tooltip(row)));
      angle = end;
    }
    return chart;
  }

  // 月別収支（G-02 / G-03）
  function renderTrend() {
    const months = [];
    for (let i = 5; i >= 0; i--) {
      const { year, month } = shiftMonth(view.year, view.month, -i);
      months.push({ year, month, ...totalsOf(entriesOfMonth(year, month)) });
    }
    const table = el('table', {},
      el('caption', { class: 'sr-only', text: '月別の収支（直近 6 か月）' }),
      el('thead', {}, el('tr', {},
        el('th', { scope: 'col', text: '月' }),
        el('th', { scope: 'col', class: 'num', text: '収入' }),
        el('th', { scope: 'col', class: 'num', text: '支出' }),
        el('th', { scope: 'col', class: 'num', text: '収支' }))),
      el('tbody', {}, months.map((m) => el('tr', {},
        el('td', { text: `${m.month}月` }),
        el('td', { class: 'num income', text: yen(m.income) }),
        el('td', { class: 'num expense', text: yen(m.expense) }),
        el('td', { class: `num${m.balance < 0 ? ' expense' : ''}`, text: yen(m.balance) })))));
    $('trend-body').replaceChildren(el('div', { class: 'trend-chart' }, barChart(months)), table);
  }

  function niceCeil(value) {
    const power = 10 ** Math.floor(Math.log10(value));
    const n = value / power;
    const nice = n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10;
    return nice * power;
  }

  function barChart(months) {
    const W = 920;
    const H = 260;
    const pad = { left: 96, right: 16, top: 12, bottom: 32 };
    const chartW = W - pad.left - pad.right;
    const chartH = H - pad.top - pad.bottom;
    const max = Math.max(0, ...months.flatMap((m) => [m.income, m.expense]));
    const top = max === 0 ? 10000 : niceCeil(max);
    const y = (v) => pad.top + chartH * (1 - v / top);

    const chart = svg('svg', {
      viewBox: `0 0 ${W} ${H}`, role: 'img',
      'aria-label': '直近 6 か月の収入と支出の棒グラフ。数値は下の表を参照',
    });
    for (let i = 0; i <= 4; i++) {
      const v = (top * i) / 4;
      chart.append(svg('line', { x1: pad.left, x2: W - pad.right, y1: y(v), y2: y(v), stroke: i === 0 ? '#9aa3af' : '#e5e7eb' }));
      const label = svg('text', { x: pad.left - 8, y: y(v) + 4, 'text-anchor': 'end', 'font-size': 12, fill: '#5b6472' });
      label.textContent = yen(v);
      chart.append(label);
    }
    const group = chartW / months.length;
    const barW = group * 0.28;
    months.forEach((m, i) => {
      const x0 = pad.left + group * i;
      const bar = (value, offset, color, kind) => svg('rect', {
        x: x0 + group * offset, y: y(value), width: barW, height: y(0) - y(value), fill: color, rx: 2,
      }, `${m.year}年${m.month}月 ${kind}: ${yen(value)}`);
      chart.append(bar(m.income, 0.2, '#1d4ed8', '収入'), bar(m.expense, 0.52, '#c81e1e', '支出'));
      const label = svg('text', { x: x0 + group / 2, y: H - 10, 'text-anchor': 'middle', 'font-size': 13, fill: '#1f2937' });
      label.textContent = `${m.month}月`;
      chart.append(label);
    });
    return chart;
  }

  // ---- 予算の操作（UC-05） -----------------------------------------------

  function validateBudget(input) {
    const value = input.value.trim();
    if (input.validity.badInput || value === '' || !/^\d+$/.test(value)) return MSG.budgetAmount;
    const n = Number(value);
    if (n < 1 || n > MAX_AMOUNT) return MSG.budgetAmount;
    return '';
  }

  function startBudget(current) {
    budgetUi.editing = true;
    budgetUi.draft = current == null ? '' : String(current);
    budgetUi.error = '';
    render();
  }

  function cancelBudget() {
    budgetUi.editing = false;
    budgetUi.error = '';
    render();
    focusFirst('#budget-change', '#budget-set');
  }

  function saveBudget(input) {
    const error = validateBudget(input);
    budgetUi.draft = input.value;
    if (error) {
      budgetUi.error = error;
      render();
      return;
    }
    try {
      transaction(() => { data.budgets[monthKey(view.year, view.month)] = Number(input.value.trim()); });
    } catch {
      budgetUi.error = MSG.budgetSaveFailed;
      render();
      return;
    }
    budgetUi.editing = false;
    budgetUi.error = '';
    render();
    focusFirst('#budget-change', '#budget-set');
  }

  // ---- 明細入力ダイアログ（UC-02 / UC-03） --------------------------------

  const entryDialog = $('entry-dialog');
  const entryForm = $('entry-form');
  const fDate = $('f-date');
  const fCategory = $('f-category');
  const fAmount = $('f-amount');
  const fMemo = $('f-memo');
  const entrySubmit = $('entry-submit');
  const entryFormError = $('entry-form-error');
  const kindRadios = [...entryForm.querySelectorAll('input[name="kind"]')];

  const FIELDS = {
    date: { input: () => [fDate], error: $('e-date') },
    kind: { input: () => kindRadios, error: $('e-kind') },
    category: { input: () => [fCategory], error: $('e-category') },
    amount: { input: () => [fAmount], error: $('e-amount') },
    memo: { input: () => [fMemo], error: $('e-memo') },
  };

  const selectedKind = () => (kindRadios.find((r) => r.checked) || {}).value || '';

  function setKind(kind) {
    for (const r of kindRadios) r.checked = r.value === kind;
  }

  // C-02: 選んだ収支区分のカテゴリだけを選択肢にする
  function fillCategories(kind, selectedId) {
    const options = CATEGORIES
      .filter((c) => c.kind === kind)
      .sort((a, b) => a.position - b.position)
      .map((c) => el('option', { value: String(c.id), text: c.name }));
    fCategory.replaceChildren(el('option', { value: '', text: '選択してください' }), ...options);
    fCategory.value = selectedId ? String(selectedId) : '';
  }

  function validateEntry() {
    const errors = {};
    const date = fDate.value;
    if (fDate.validity.badInput) errors.date = MSG.dateInvalid;
    else if (!date) errors.date = MSG.dateRequired;
    else if (!isRealDate(date) || date < MIN_DATE || date > MAX_DATE) errors.date = MSG.dateInvalid;

    const kind = selectedKind();
    if (!kind) errors.kind = MSG.kindRequired;

    const category = categoryById(Number(fCategory.value));
    if (!category) errors.category = MSG.categoryRequired;
    else if (kind && category.kind !== kind) errors.category = MSG.categoryMismatch;

    const amount = fAmount.value.trim();
    if (fAmount.validity.badInput) errors.amount = MSG.amountRange;
    else if (amount === '') errors.amount = MSG.amountRequired;
    else if (!/^\d+$/.test(amount) || Number(amount) < 1 || Number(amount) > MAX_AMOUNT) errors.amount = MSG.amountRange;

    if (charLength(fMemo.value.trim()) > MAX_MEMO) errors.memo = MSG.memoLength;
    return errors;
  }

  function showFieldError(name, message) {
    const field = FIELDS[name];
    field.error.textContent = message || '';
    for (const input of field.input()) {
      if (message) input.setAttribute('aria-invalid', 'true');
      else input.removeAttribute('aria-invalid');
    }
  }

  function clearEntryErrors() {
    for (const name of Object.keys(FIELDS)) showFieldError(name, '');
    entryFormError.textContent = '';
  }

  // 必須項目がそろうまで「登録」「保存」を押せなくする
  function updateSubmit() {
    const filled = fDate.value && selectedKind() && fCategory.value && (fAmount.value.trim() !== '' || fAmount.validity.badInput);
    entrySubmit.disabled = !filled;
  }

  // 入力し直してエラーが解消した欄だけ、エラー表示を消す
  function onEntryInput() {
    const errors = validateEntry();
    for (const name of Object.keys(FIELDS)) {
      if (FIELDS[name].error.textContent && !errors[name]) showFieldError(name, '');
    }
    updateSubmit();
  }

  function openEntryDialog(mode, id) {
    clearEntryErrors();
    if (mode === 'edit') {
      const entry = data.entries.find((e) => e.id === id);
      if (!entry) { showBanner(MSG.entryNotFound); return; }
      entryState = { mode, id, focusSelector: `[data-action="edit"][data-id="${id}"]` };
      fDate.value = entry.occurredOn;
      setKind(entry.kind);
      fillCategories(entry.kind, entry.categoryId);
      fAmount.value = String(entry.amount);
      fMemo.value = entry.memo || '';
    } else {
      entryState = { mode: 'new', id: null, focusSelector: '#add-entry' };
      const today = new Date();
      const isCurrentMonth = today.getFullYear() === view.year && today.getMonth() + 1 === view.month;
      fDate.value = isCurrentMonth ? toISODate(today) : `${monthKey(view.year, view.month)}-01`;
      setKind('expense');
      fillCategories('expense');
      fAmount.value = '';
      fMemo.value = '';
    }
    $('entry-dialog-title').textContent = mode === 'edit' ? '明細を編集' : '明細を追加';
    entrySubmit.textContent = mode === 'edit' ? '保存' : '登録';
    updateSubmit();
    entryDialog.showModal();
    fDate.focus();
  }

  entryForm.addEventListener('submit', (ev) => {
    ev.preventDefault();
    entryFormError.textContent = '';
    const errors = validateEntry();
    for (const name of Object.keys(FIELDS)) showFieldError(name, errors[name]);
    const firstInvalid = Object.keys(FIELDS).find((name) => errors[name]);
    if (firstInvalid) {
      FIELDS[firstInvalid].input()[0].focus();
      return;
    }

    const memo = fMemo.value.trim();
    const record = {
      occurredOn: fDate.value,
      kind: selectedKind(),
      categoryId: Number(fCategory.value),
      amount: Number(fAmount.value.trim()),
      memo: memo === '' ? null : memo,
    };

    entrySubmit.disabled = true;
    try {
      if (entryState.mode === 'edit') {
        const entry = data.entries.find((e) => e.id === entryState.id);
        if (!entry) { entryFormError.textContent = MSG.entryNotFound; return; }
        transaction(() => Object.assign(entry, record, { updatedAt: Date.now() }));
      } else {
        transaction(() => {
          data.entries.push({ id: data.nextId++, ...record, createdAt: Date.now(), updatedAt: Date.now() });
        });
      }
    } catch {
      entryFormError.textContent = entryState.mode === 'edit' ? MSG.entryUpdateFailed : MSG.entryCreateFailed;
      return;
    } finally {
      updateSubmit();
    }
    render();
    closeEntryDialog();
  });

  for (const r of kindRadios) {
    r.addEventListener('change', () => {
      fillCategories(selectedKind());
      onEntryInput();
    });
  }
  for (const input of [fDate, fCategory, fAmount, fMemo]) {
    input.addEventListener('input', onEntryInput);
    input.addEventListener('change', onEntryInput);
  }
  // ダイアログを閉じたら、開いたボタンにフォーカスを戻す（ボタンが再描画で消えていれば代わりのボタンへ）。
  // 保存の成功時は再描画で元のボタンが作り直されるため、close イベントを待たずにその場で戻す。
  const restoreEntryFocus = () => focusFirst(entryState.focusSelector, '#add-entry');
  function closeEntryDialog() {
    entryDialog.close();
    restoreEntryFocus();
  }
  $('entry-cancel').addEventListener('click', closeEntryDialog);
  entryDialog.addEventListener('close', restoreEntryFocus); // Esc キーで閉じたとき

  // ---- 削除確認ダイアログ（UC-04 / UC-06） --------------------------------

  const confirmDialog = $('confirm-dialog');
  const confirmOk = $('confirm-ok');

  function openConfirm({ title, body, onConfirm, focusSelector, fallbackSelector, okLabel = '削除する', okClass = 'danger' }) {
    confirmState = { onConfirm, focusSelector, fallbackSelector };
    $('confirm-title').textContent = title;
    $('confirm-body').textContent = body;
    $('confirm-error').textContent = '';
    confirmOk.textContent = okLabel;
    confirmOk.className = okClass;
    confirmOk.disabled = false;
    confirmDialog.showModal();
    $('confirm-cancel').focus();
  }

  function confirmEntryDelete(id) {
    const entry = data.entries.find((e) => e.id === id);
    if (!entry) { showBanner(MSG.entryNotFound); return; }
    const category = categoryById(entry.categoryId);
    openConfirm({
      title: '明細を削除しますか？',
      body: `${formatDate(entry.occurredOn)} ${category.name} ${yen(entry.amount)} を削除します。`,
      focusSelector: `[data-action="delete"][data-id="${id}"]`,
      fallbackSelector: '#add-entry',
      onConfirm: () => transaction(() => {
        const index = data.entries.findIndex((e) => e.id === id);
        if (index === -1) throw new Error('not found');
        data.entries.splice(index, 1);
      }),
    });
  }

  function confirmBudgetDelete() {
    const key = monthKey(view.year, view.month);
    openConfirm({
      title: '予算を削除しますか？',
      body: `${view.year}年${view.month}月の予算を削除し、未設定に戻します。`,
      focusSelector: '#budget-delete',
      fallbackSelector: '#budget-set',
      onConfirm: () => transaction(() => { delete data.budgets[key]; }),
    });
  }

  confirmOk.addEventListener('click', () => {
    confirmOk.disabled = true;
    try {
      confirmState.onConfirm();
    } catch {
      $('confirm-error').textContent = MSG.deleteFailed;
      confirmOk.disabled = false;
      return;
    }
    render();
    closeConfirm();
  });

  const restoreConfirmFocus = () => {
    if (confirmState) focusFirst(confirmState.focusSelector, confirmState.fallbackSelector, '#add-entry');
  };
  function closeConfirm() {
    confirmDialog.close();
    restoreConfirmFocus();
  }
  $('confirm-cancel').addEventListener('click', closeConfirm);
  confirmDialog.addEventListener('close', restoreConfirmFocus); // Esc キーで閉じたとき

  // ---- 月の切り替え（UC-01） ---------------------------------------------

  function changeMonth(delta) {
    view = shiftMonth(view.year, view.month, delta);
    budgetUi.editing = false;
    budgetUi.error = '';
    render();
  }
  $('prev-month').addEventListener('click', () => changeMonth(-1));
  $('next-month').addEventListener('click', () => changeMonth(1));
  $('add-entry').addEventListener('click', () => openEntryDialog('new'));

  // ---- プロトタイプ用の操作 ----------------------------------------------

  function sampleData() {
    const sample = emptyData();
    const add = (year, month, day, categoryId, amount, memo) => {
      const last = new Date(year, month, 0).getDate();
      const kind = categoryById(categoryId).kind;
      const stamp = Date.now() + sample.nextId;
      sample.entries.push({
        id: sample.nextId++, occurredOn: `${monthKey(year, month)}-${pad(Math.min(day, last))}`,
        kind, categoryId, amount, memo: memo || null, createdAt: stamp, updatedAt: stamp,
      });
    };
    for (let i = 5; i >= 0; i--) {
      const { year, month } = shiftMonth(view.year, view.month, -i);
      add(year, month, 25, 10, 250000, '');
      if (month === 6 || month === 12) add(year, month, 10, 11, 300000, '');
      if (i % 2 === 0) add(year, month, 20, 12, 15000 + i * 1000, 'フリマアプリの売上');
      add(year, month, 27, 4, 80000, '家賃');
      add(year, month, 12, 5, 9200 + i * 450, '電気・ガス');
      add(year, month, 15, 6, 6480, 'スマートフォン');
      add(year, month, 3, 1, 3480, 'スーパー');
      add(year, month, 9, 1, 1200, 'ランチ');
      add(year, month, 18, 1, 5420, 'まとめ買い');
      add(year, month, 28, 1, 860, 'コンビニ');
      add(year, month, 7, 2, 1980, '洗剤・ティッシュ');
      add(year, month, 14, 3, 2400 + i * 200, '定期外の電車代');
      add(year, month, 22, 7, 8000, '映画とディナー。友人の誕生日のお祝いで、少し奮発してコース料理にした');
      if (i % 3 === 1) add(year, month, 5, 8, 3200, '歯医者');
    }
    sample.budgets[monthKey(view.year, view.month)] = 200000;
    const prev = shiftMonth(view.year, view.month, -1);
    sample.budgets[monthKey(prev.year, prev.month)] = 150000;
    return sample;
  }

  // 確認はブラウザの confirm() ではなく、ページ内の確認ダイアログで行う
  function replaceAllData(next) {
    transaction(() => { data = next; });
    budgetUi.editing = false;
    budgetUi.error = '';
  }

  $('seed-data').addEventListener('click', () => openConfirm({
    title: 'サンプルデータを入れますか？',
    body: '今のデータを消して、直近 6 か月分のサンプルデータを入れます。',
    okLabel: '入れる',
    okClass: 'primary',
    focusSelector: '#seed-data',
    onConfirm: () => replaceAllData(sampleData()),
  }));

  $('reset-data').addEventListener('click', () => openConfirm({
    title: 'データをすべて消しますか？',
    body: 'すべての明細と予算を消します。',
    okLabel: '消す',
    focusSelector: '#reset-data',
    onConfirm: () => replaceAllData(emptyData()),
  }));

  // ---- 初期表示（D-02） --------------------------------------------------

  data = loadData();
  render();
})();
