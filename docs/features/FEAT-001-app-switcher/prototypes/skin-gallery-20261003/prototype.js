// Palette-only comparison of the existing overlay. All mutable state is memory-only.
const themes = {
  A: { name: '冰川白', category: '浅色 · 冷灰 / 钴蓝', panel: '#EDF1F5', surface: '#FFFFFF', hover: '#E5EDF8', selected: '#DCE8FC', text: '#1F2937', secondary: '#55616F', accent: '#245BC9', edge: '#B6C1CE', empty: '#E4EAF0', base: '#CCD6E0', warning: '#8C410E', 'error-bg': '#FFF1DF', depth: '2px', scheme: 'light' },
  B: { name: '雾松', category: '浅色 · 雾绿 / 松针', panel: '#E8EFEB', surface: '#F8FAF7', hover: '#E0ECE3', selected: '#CEE4D7', text: '#263A31', secondary: '#4C6054', accent: '#21664C', edge: '#A7BAAE', empty: '#DFE8E1', base: '#C3D1C7', warning: '#82450D', 'error-bg': '#FFF1D8', depth: '3px', scheme: 'light' },
  C: { name: '墨金', category: '深色 · 中性黑 / 琥珀', panel: '#121314', surface: '#242526', hover: '#343536', selected: '#393329', text: '#F4F4F2', secondary: '#B6B9B8', accent: '#F5CB69', edge: '#565958', empty: '#191B1C', base: '#090A0A', warning: '#FFC0AE', 'error-bg': '#3A2725', depth: '2px', scheme: 'dark' },
  D: { name: '深潮', category: '深色 · 炭灰 / 海盐绿', panel: '#192623', surface: '#2A3A35', hover: '#384D44', selected: '#264E43', text: '#E9F2ED', secondary: '#ADC1B6', accent: '#8CDAC0', edge: '#62796D', empty: '#202E28', base: '#10201A', warning: '#F5CD92', 'error-bg': '#393025', depth: '2px', scheme: 'dark' },
  E: { name: '云霞', category: '浅色 · 中性暖灰 / 玫瑰', panel: '#F0EBEC', surface: '#FCF9F9', hover: '#F1E0E3', selected: '#F0D3DB', text: '#382D33', secondary: '#67535D', accent: '#983A5D', edge: '#C5AEB7', empty: '#E8E1E3', base: '#D7C9CE', warning: '#844215', 'error-bg': '#FFF0DE', depth: '3px', scheme: 'light' },
  current: { name: '当前石墨', category: '对照 · 0.5.5 石墨配色近似', panel: '#23282D', surface: '#31363D', hover: '#3B4249', selected: '#364754', text: '#ECEEF0', secondary: '#B3BDC9', accent: '#ADC5D6', edge: '#4A4F56', empty: '#282D33', base: '#11151B', warning: '#FFC36B', 'error-bg': '#403528', depth: '3px', scheme: 'dark' }
};
const candidates = ['A', 'B', 'C', 'D', 'E'];
const examples = {
  W: { name: '微信', icon: 'wechat' }, E: { name: 'Mail', icon: 'mail' }, T: { name: 'Terminal', icon: 'terminal' }, P: { name: 'Photos', icon: 'photos' },
  A: { name: 'Calendar', icon: 'calendar' }, S: { name: 'Spotify', icon: 'spotify' }, D: { name: 'Safari', icon: 'safari' }, F: { name: 'Finder', icon: 'finder' }, G: { name: 'Google Chrome', icon: 'chrome' },
  C: { name: 'ChatGPT', icon: 'chatgpt' }, N: { name: 'Notion', icon: 'notion' }, M: { name: '备忘录', icon: 'notes' }
};
const $ = selector => document.querySelector(selector);
let variant = 'A';
let selected = 'G';
let scene = 'normal';
let mapping = {};
let dragging = null;
let held = null;
const numberRow = '1234567890-+';
const letterRows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];

function createIcon(name) {
  const image = document.createElement('img');
  image.src = `assets/${name}.png`;
  image.alt = '';
  image.draggable = false;
  image.width = 128;
  image.height = 128;
  return image;
}

function resetMapping() {
  mapping = scene === 'empty' ? {} : structuredClone(examples);
  if (scene === 'dense') {
    const sample = Object.values(examples);
    [...numberRow + letterRows.join('')].forEach((key, index) => {
      mapping[key] = { ...sample[index % sample.length], name: index < sample.length ? sample[index].name : `示例应用 ${index + 1}` };
    });
  }
  if (scene === 'long') mapping.G.name = 'Google Chrome 企业工作空间与项目研究';
  selected = mapping.G ? 'G' : null;
  renderKeyboard();
  $('.panel').hidden = false;
  $('#reopen').hidden = true;
}

function renderKeyboard() {
  const keyboard = $('#keyboard');
  keyboard.replaceChildren();
  keyboard.classList.toggle('dense', scene === 'dense');
  keyboard.hidden = scene === 'empty';
  $('#empty-state').hidden = scene !== 'empty';
  $('#app-count').textContent = `${Object.keys(mapping).length} 个应用`;
  const rows = scene === 'dense' ? [numberRow, ...letterRows] : letterRows;
  for (const row of rows) {
    const rowElement = document.createElement('div');
    rowElement.className = 'key-row';
    for (const key of row) {
      const app = mapping[key];
      const button = document.createElement('button');
      button.className = `key${app ? '' : ' empty'}`;
      button.type = 'button';
      button.dataset.key = key;
      button.setAttribute('aria-label', app ? `${key}，${app.name}，模拟切换` : `${key}，未分配`);
      button.setAttribute('aria-disabled', String(!app));
      button.tabIndex = app ? 0 : -1;
      button.title = app ? `${key} · ${app.name}` : `${key} · 未分配`;
      const face = document.createElement('span');
      face.className = 'key-face';
      const letter = document.createElement('span');
      letter.className = 'key-letter';
      letter.textContent = key;
      face.append(letter);
      if (app) {
        face.append(createIcon(app.icon));
        const label = document.createElement('span');
        label.className = 'key-name';
        label.textContent = app.name;
        face.append(label);
        button.draggable = true;
        button.addEventListener('pointerenter', () => select(key));
        button.addEventListener('focus', () => select(key));
        button.addEventListener('click', () => activate(key));
        button.addEventListener('dragstart', event => {
          dragging = key;
          event.dataTransfer.setData('text/plain', key);
          event.dataTransfer.effectAllowed = 'move';
        });
        button.addEventListener('dragend', clearDrag);
      }
      button.addEventListener('dragover', event => {
        if (!dragging) return;
        event.preventDefault();
        button.classList.add('drag-target');
      });
      button.addEventListener('dragleave', () => button.classList.remove('drag-target'));
      button.addEventListener('drop', event => {
        if (!dragging) return;
        event.preventDefault();
        const from = dragging;
        if (from !== key) {
          const source = mapping[from];
          if (mapping[key]) mapping[from] = mapping[key]; else delete mapping[from];
          mapping[key] = source;
          selected = key;
        }
        clearDrag();
        renderKeyboard();
        $('#result').textContent = `${from} → ${key} · 演示键位`;
      });
      button.append(face);
      rowElement.append(button);
    }
    keyboard.append(rowElement);
  }
  select(selected);
}

function clearDrag() {
  dragging = null;
  document.querySelectorAll('.drag-target').forEach(element => element.classList.remove('drag-target'));
}

function select(key) {
  selected = mapping[key] ? key : null;
  document.querySelectorAll('.key').forEach(button => {
    const active = button.dataset.key === selected;
    button.classList.toggle('selected', active);
    if (mapping[button.dataset.key]) button.setAttribute('aria-pressed', String(active));
  });
  $('#selected-name').textContent = selected ? mapping[selected].name : '暂无选择';
  $('.panel-footer').classList.toggle('error', scene === 'error');
  $('#result').textContent = scene === 'error' ? '未能切换，请重试。' : selected || '';
}

function activate(key) {
  if (!mapping[key]) return;
  select(key);
  if (scene !== 'error') $('#result').textContent = `${key} · 已模拟选择`;
}

function changeVariant(next, writeURL = true) {
  variant = candidates.includes(next) ? next : 'A';
  const baseline = $('#baseline').checked;
  const id = baseline ? 'current' : variant;
  const theme = themes[id];
  const panel = $('.panel');
  panel.dataset.theme = id;
  for (const [role, value] of Object.entries(theme)) {
    if (!['name', 'category', 'scheme'].includes(role)) panel.style.setProperty(`--${role}`, value);
  }
  panel.style.colorScheme = theme.scheme;
  $('#theme-name').textContent = theme.name;
  $('#theme-letter').textContent = baseline ? '·' : variant;
  $('#panel-theme-label').textContent = theme.name;
  $('#settings-theme').textContent = theme.name;
  $('#theme-category').textContent = theme.category;
  $('#cycle-label').textContent = baseline ? '对照 · 当前石墨' : `${variant} / 5 · ${theme.name}`;
  document.querySelectorAll('.theme-choice').forEach(button => button.setAttribute('aria-pressed', String(button.dataset.theme === variant && !baseline)));
  $('#palette-swatches').replaceChildren();
  for (const [role, label] of [['panel', '面板'], ['surface', '键帽'], ['selected', '选中'], ['accent', '焦点'], ['text', '文字']]) {
    const item = document.createElement('span');
    item.className = 'palette-color';
    const swatch = document.createElement('i');
    swatch.style.background = theme[role];
    const code = document.createElement('code');
    code.textContent = theme[role];
    item.append(swatch, document.createTextNode(label), code);
    $('#palette-swatches').append(item);
  }
  if (writeURL) {
    const url = new URL(location.href);
    url.searchParams.set('variant', variant);
    url.searchParams.delete('baseline');
    if (baseline) url.searchParams.set('baseline', '1');
    history.replaceState(null, '', url);
  }
}

function cycle(direction) {
  $('#baseline').checked = false;
  changeVariant(candidates[(candidates.indexOf(variant) + direction + candidates.length) % candidates.length]);
}

for (const id of candidates) {
  const button = document.createElement('button');
  button.className = 'theme-choice';
  button.dataset.theme = id;
  button.title = `${id} · ${themes[id].name}`;
  const swatch = document.createElement('span');
  swatch.className = 'theme-dot';
  swatch.style.setProperty('--dot', themes[id].panel);
  swatch.style.setProperty('--dot-accent', themes[id].accent);
  button.append(swatch, document.createTextNode(`${id} ${themes[id].name}`));
  button.addEventListener('click', () => { $('#baseline').checked = false; changeVariant(id); });
  $('#theme-options').append(button);
}
$('#baseline').addEventListener('change', () => changeVariant(variant));
$('#scene').addEventListener('change', event => { scene = event.target.value; resetMapping(); });
document.querySelectorAll('[name="background"]').forEach(input => input.addEventListener('change', () => { $('.stage').dataset.background = input.value; }));
$('#reset').addEventListener('click', resetMapping);
$('#previous').addEventListener('click', () => cycle(-1));
$('#next').addEventListener('click', () => cycle(1));
$('#panel-theme').addEventListener('click', () => cycle(1));
$('#settings').addEventListener('click', () => $('#settings-dialog').showModal());
$('#dismiss').addEventListener('click', () => { $('.panel').hidden = true; $('#reopen').hidden = false; });
$('#reopen').addEventListener('click', () => { $('.panel').hidden = false; $('#reopen').hidden = true; });
document.addEventListener('keydown', event => {
  if (event.metaKey || event.ctrlKey || event.altKey || event.isComposing || event.repeat || $('#settings-dialog').open) return;
  if (event.target.closest('input,select,textarea,[contenteditable="true"]')) return;
  if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') { event.preventDefault(); cycle(event.key === 'ArrowRight' ? 1 : -1); return; }
  if ($('.panel').hidden) return;
  const key = event.code.startsWith('Key') ? event.code.slice(3) : event.code.startsWith('Digit') ? event.code.slice(5) : event.code === 'Minus' ? '-' : event.code === 'Equal' ? '+' : null;
  if (mapping[key]) {
    event.preventDefault();
    activate(key);
    held = key;
    document.querySelector(`[data-key="${key}"]`)?.classList.add('held');
  }
  if (event.key === 'Escape') $('#dismiss').click();
  if (event.key === 'Enter' && !event.target.closest('button')) { event.preventDefault(); activate(selected); }
});
function clearHeld() {
  if (held) document.querySelector(`[data-key="${held}"]`)?.classList.remove('held');
  held = null;
}
document.addEventListener('keyup', clearHeld);
window.addEventListener('blur', () => { clearHeld(); clearDrag(); });
window.addEventListener('popstate', () => {
  const params = new URLSearchParams(location.search);
  $('#baseline').checked = params.get('baseline') === '1';
  changeVariant(params.get('variant'), false);
});
const params = new URLSearchParams(location.search);
$('#baseline').checked = params.get('baseline') === '1';
resetMapping();
changeVariant(params.get('variant'), false);
lucide.createIcons();
