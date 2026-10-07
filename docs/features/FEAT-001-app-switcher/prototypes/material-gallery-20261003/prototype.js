// Isolated material demo. Interaction copied from the prior throwaway study; no native actions.
const themes = {
  A: { name: '曜石玻璃', category: '烟黑透光 / 薄玻璃键面', material: '磨砂玻璃', blur: '28 px', travel: '1 px', panel: '#282E33', surface: '#343B41', hover: '#48545E', selected: '#435361', text: '#F5F7FA', secondary: '#E0E5EC', accent: '#D6E5F3', edge: '#8D9BA7', empty: '#2D3339', base: '#1B2127', warning: '#FFD5A2', 'error-bg': '#402F1F', depth: '1px', scheme: 'dark' },
  B: { name: '钛银缎面', category: '银灰散射 / 细金属倒角', material: '缎面金属', blur: '42 px', travel: '2 px', panel: '#C6CDD3', surface: '#DEE3E8', hover: '#E8EBEE', selected: '#C9D4DE', text: '#1F2932', secondary: '#25313C', accent: '#344E65', edge: '#8E9BA6', empty: '#C7CFD6', base: '#B2BDC8', warning: '#743E10', 'error-bg': '#FFF0DA', depth: '2px', scheme: 'light' },
  C: { name: '月白陶瓷', category: '乳白漫反射 / 微凸瓷面', material: '细腻陶瓷', blur: '38 px', travel: '3 px', panel: '#EFF1F4', surface: '#F8F9FB', hover: '#E6EBF1', selected: '#DDE4EB', text: '#27313D', secondary: '#536171', accent: '#526B89', edge: '#B4C0CE', empty: '#E8ECF0', base: '#D8E0E8', warning: '#7C410D', 'error-bg': '#FFF1DD', depth: '3px', scheme: 'light' },
  D: { name: '墨金', category: '近黑哑光 / 香槟金切边', material: '哑光金属', blur: '22 px', travel: '2 px', panel: '#17181B', surface: '#27272B', hover: '#37363A', selected: '#3C352E', text: '#F4F2EE', secondary: '#D5CEC2', accent: '#E0C28A', edge: '#686257', empty: '#1C1C20', base: '#101114', warning: '#FFD0B8', 'error-bg': '#402C26', depth: '2px', scheme: 'dark' },
  current: { name: '当前石墨', category: '对照 · 0.5.5 石墨配色近似', panel: '#23282D', surface: '#31363D', hover: '#3B4249', selected: '#364754', text: '#ECEEF0', secondary: '#B3BDC9', accent: '#ADC5D6', edge: '#4A4F56', empty: '#282D33', base: '#11151B', warning: '#FFC36B', 'error-bg': '#403528', depth: '3px', scheme: 'dark' }
};
const candidates = ['A', 'B', 'C', 'D'];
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
  image.src = `../skin-gallery-20261003/assets/${name}.png`;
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
    if (!['name', 'category', 'scheme', 'material', 'blur', 'travel'].includes(role)) panel.style.setProperty(`--${role}`, value);
  }
  panel.style.colorScheme = theme.scheme;
  $('#theme-name').textContent = theme.name;
  $('#theme-letter').textContent = baseline ? '·' : variant;
  $('#panel-theme-label').textContent = theme.name;
  $('#settings-theme').textContent = theme.name;
  $('#theme-category').textContent = theme.category;
  $('#cycle-label').textContent = baseline ? '对照 · 旧键帽' : `${variant} / 4 · ${theme.name}`;
  document.querySelectorAll('.theme-choice').forEach(button => button.setAttribute('aria-pressed', String(button.dataset.theme === variant && !baseline)));
  $('#palette-swatches').replaceChildren();
  for (const [role, label] of [['material', '材质'], ['blur', '背景模糊'], ['travel', '按压深度']]) {
    const item = document.createElement('span');
    item.className = 'material-value';
    const value = document.createElement('strong');
    value.textContent = theme[role] || '原版对照';
    item.append(document.createTextNode(label), value);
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
$('#wallpaper').addEventListener('change', event => { $('.stage').dataset.wallpaper = event.target.value; });
$('#wallpaper-position').addEventListener('input', event => { $('.stage').style.setProperty('--wallpaper-y', `${event.target.value}%`); });
$('#opaque').addEventListener('change', event => { $('.panel').classList.toggle('opaque', event.target.checked); });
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
