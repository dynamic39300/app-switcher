"use strict";

const $ = (selector) => document.querySelector(selector);
const iconRoot = "../smoked-glass-20261003/assets/";
const samples = [
  ["W", "微信", "wechat"], ["E", "Mail", "mail"], ["T", "Terminal", "terminal"],
  ["P", "Photos", "photos"], ["A", "Calendar", "calendar"], ["S", "Spotify", "spotify"],
  ["D", "Safari", "safari"], ["F", "Finder", "finder"], ["G", "Google Chrome", "chrome"],
  ["C", "ChatGPT", "chatgpt"], ["N", "Notion", "notion"], ["M", "备忘录", "notes"],
];
const standardRows = ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"];
const denseRows = ["1234567890-+", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"];
let rows = standardRows;
let mapping = {};
let selected = "G";
let drag = null;
let suppressClick = false;
let suppressTimer;
let interactionMessage = "";
const panel = $("#panel");
const keyboard = $("#keyboard");
const dialog = $("#options-dialog");

function resetMapping() {
  cancelDrag();
  rows = $("#scene").value === "dense" ? denseRows : standardRows;
  mapping = Object.fromEntries(samples.map(([key, name, icon]) => [key, { name, icon }]));
  if ($("#scene").value === "empty") mapping = {};
  if ($("#scene").value === "long") {
    mapping.G.name = "Google Chrome Canary / Product Design Review";
    mapping.T.name = "Terminal / AppSwitcher Development Workspace";
  }
  if ($("#scene").value === "dense") {
    rows.join("").split("").forEach((key, index) => {
      if (!mapping[key]) mapping[key] = { name: `演示应用 ${index + 1}`, icon: samples[index % samples.length][2] };
    });
  }
  selected = mapping.G ? "G" : Object.keys(mapping)[0];
  interactionMessage = "";
  panel.dataset.error = "false";
  document.body.classList.toggle("dense", $("#scene").value === "dense");
  render();
}

function render() {
  keyboard.replaceChildren();
  for (const row of rows) {
    const rowElement = document.createElement("div");
    rowElement.className = "key-row";
    for (const key of row) {
      const app = mapping[key];
      const button = document.createElement("button");
      button.type = "button";
      button.className = `key${app ? "" : " empty"}`;
      button.dataset.key = key;
      button.setAttribute("aria-label", `${key}，${app?.name || "空按键"}`);
      button.setAttribute("aria-disabled", String(!app));
      button.tabIndex = app ? 0 : -1;
      button.title = app ? `${app.name} · ${key}` : `${key} · 空按键`;
      const letter = document.createElement("span");
      letter.className = "key-letter";
      letter.textContent = key;
      button.append(letter);
      if (app) {
        const face = document.createElement("span");
        face.className = "key-face";
        const glass = document.createElement("img");
        glass.className = "key-pattern";
        glass.src = patternSource(document.body.dataset.material);
        glass.alt = "";
        glass.draggable = false;
        face.append(glass);
        const image = document.createElement("img");
        image.className = "app-icon";
        image.src = `${iconRoot}${app.icon}.png`;
        image.alt = "";
        image.draggable = false;
        const label = document.createElement("span");
        label.className = "app-name";
        label.textContent = app.name;
        face.append(image, label);
        button.append(face);
        button.addEventListener("pointerenter", () => { if (!drag) select(key); });
        button.addEventListener("focus", () => select(key));
        button.addEventListener("click", () => { if (!suppressClick) activate(key); });
        button.addEventListener("pointerdown", (event) => startDrag(event, key));
      }
      rowElement.append(button);
    }
    keyboard.append(rowElement);
  }
  $("#app-count").textContent = `${Object.keys(mapping).length} 个应用`;
  keyboard.hidden = !Object.keys(mapping).length;
  $("#empty").hidden = !keyboard.hidden;
  updateMappingControls();
  select(selected);
}

function select(key, scroll = false) {
  if (key && !mapping[key]) return;
  selected = key;
  for (const button of keyboard.querySelectorAll(".key")) button.classList.toggle("selected", button.dataset.key === key);
  const app = mapping[key];
  $("#current-name").textContent = app?.name || "暂无应用";
  $("#current-icon").hidden = !app;
  if (app) $("#current-icon").src = `${iconRoot}${app.icon}.png`;
  $("#current-key").textContent = key || "—";
  $("#status-text").textContent = interactionMessage;
  if (scroll) keyElement(key)?.scrollIntoView({ block: "nearest", inline: "nearest" });
}

function keyElement(key) {
  return [...keyboard.querySelectorAll(".key")].find((element) => element.dataset.key === key);
}

function activate(key) {
  if (panel.hidden || dialog.open || $("#material-dialog").open || !mapping[key]) return;
  select(key);
  if ($("#scene").value === "error") {
    panel.dataset.error = "true";
    interactionMessage = "切换失败，可重试";
    $("#status-text").textContent = interactionMessage;
    return;
  }
  const app = mapping[key];
  $("#activated-name").textContent = app.name;
  $("#activated-icon").src = `${iconRoot}${app.icon}.png`;
  $("#activation-result").hidden = false;
  closePanel();
}

function closePanel() {
  cancelDrag();
  panel.hidden = true;
  $("#closed-state").hidden = false;
  $("#reopen").focus({ preventScroll: true });
}

function openPanel() {
  panel.hidden = false;
  $("#closed-state").hidden = true;
  panel.focus({ preventScroll: true });
  select(selected, true);
}

function updateMappingControls() {
  const source = $("#move-source");
  const target = $("#move-target");
  source.replaceChildren();
  target.replaceChildren();
  for (const key of rows.join("")) {
    const targetOption = document.createElement("option");
    targetOption.value = key;
    targetOption.textContent = key;
    target.append(targetOption);
    if (mapping[key]) {
      const sourceOption = document.createElement("option");
      sourceOption.value = key;
      sourceOption.textContent = `${mapping[key].name} · ${key}`;
      source.append(sourceOption);
    }
  }
  source.disabled = !Object.keys(mapping).length;
  $("#move").disabled = source.disabled;
  source.value = selected || "";
}

function moveApp(source, target) {
  if (!mapping[source] || source === target || !rows.join("").includes(target)) return false;
  const destination = mapping[target];
  const name = mapping[source].name;
  mapping[target] = mapping[source];
  if (destination) mapping[source] = destination;
  else delete mapping[source];
  selected = target;
  interactionMessage = `${source} → ${target}`;
  render();
  $("#mapping-status").textContent = destination ? `${name} 与 ${destination.name} 已交换键位。` : `${name} 已移到 ${target}。`;
  return true;
}

function startDrag(event, key) {
  if (event.button !== 0 || event.pointerType === "touch") return;
  drag = { key, x: event.clientX, y: event.clientY, pointerId: event.pointerId, button: event.currentTarget, active: false, ghost: null, target: null };
  drag.button.setPointerCapture(event.pointerId);
}

function cancelDrag() {
  if (!drag) return;
  if (drag.button.hasPointerCapture(drag.pointerId)) drag.button.releasePointerCapture(drag.pointerId);
  drag.ghost?.remove();
  drag.button.classList.remove("drag-source");
  keyboard.querySelectorAll(".drop-ready").forEach((element) => element.classList.remove("drop-ready"));
  drag = null;
}

document.addEventListener("pointermove", (event) => {
  if (!drag || event.pointerId !== drag.pointerId) return;
  if (!drag.active && Math.hypot(event.clientX - drag.x, event.clientY - drag.y) < 6) return;
  if (!drag.active) {
    drag.active = true;
    drag.ghost = document.createElement("img");
    drag.ghost.className = "drag-ghost";
    drag.ghost.src = `${iconRoot}${mapping[drag.key].icon}.png`;
    drag.ghost.alt = "";
    document.body.append(drag.ghost);
    drag.button.classList.add("drag-source");
  }
  drag.ghost.style.left = `${event.clientX - 30}px`;
  drag.ghost.style.top = `${event.clientY - 30}px`;
  const target = document.elementFromPoint(event.clientX, event.clientY)?.closest(".key");
  drag.target = target?.dataset.key;
  keyboard.querySelectorAll(".drop-ready").forEach((element) => element.classList.remove("drop-ready"));
  if (target && drag.target !== drag.key) target.classList.add("drop-ready");
});
document.addEventListener("pointerup", (event) => {
  if (!drag || event.pointerId !== drag.pointerId) return;
  const { key, target, active } = drag;
  if (active) {
    suppressClick = true;
    clearTimeout(suppressTimer);
    suppressTimer = setTimeout(() => { suppressClick = false; }, 0);
  }
  cancelDrag();
  if (active && moveApp(key, target)) keyElement(target)?.focus({ preventScroll: true });
});
document.addEventListener("pointercancel", cancelDrag);
window.addEventListener("blur", () => {
  cancelDrag();
  keyboard.querySelectorAll(".held").forEach((element) => element.classList.remove("held"));
});

document.addEventListener("keydown", (event) => {
  if (event.isComposing || event.repeat || event.metaKey || event.ctrlKey || event.altKey || dialog.open || $("#material-dialog").open || panel.hidden) return;
  if (event.target.closest("select, input, textarea, [contenteditable='true']") || event.target.closest(".review-header, .review-footer")) return;
  if (event.key === "Escape") {
    event.preventDefault();
    if (drag) { cancelDrag(); return; }
    $("#activation-result").hidden = true;
    closePanel();
    return;
  }
  const key = event.key.toUpperCase();
  if (event.key === "Enter" && event.target.closest("button:not(.key), a")) return;
  if (mapping[key] || event.key === "Enter") {
    event.preventDefault();
    const target = mapping[key] ? key : selected;
    keyElement(target)?.classList.add("held");
    activate(target);
    return;
  }
  if (!event.key.startsWith("Arrow")) return;
  event.preventDefault();
  const available = [...keyboard.querySelectorAll(".key:not(.empty)")];
  const current = keyElement(selected);
  if (!current || !available.length) return;
  const start = current.getBoundingClientRect();
  const horizontal = event.key === "ArrowLeft" || event.key === "ArrowRight";
  const sign = event.key === "ArrowLeft" || event.key === "ArrowUp" ? -1 : 1;
  const candidates = available.filter((item) => item !== current).map((item) => {
    const rect = item.getBoundingClientRect();
    const dx = rect.x + rect.width / 2 - (start.x + start.width / 2);
    const dy = rect.y - start.y;
    const primary = horizontal ? dx : dy;
    const secondary = horizontal ? dy : dx;
    return { item, primary, score: Math.abs(primary) + Math.abs(secondary) * 2 };
  }).filter((item) => item.primary * sign > 5).sort((a, b) => a.score - b.score);
  if (candidates[0]) { select(candidates[0].item.dataset.key, true); candidates[0].item.focus({ preventScroll: true }); }
});
document.addEventListener("keyup", () => keyboard.querySelectorAll(".held").forEach((element) => element.classList.remove("held")));

function openOptions() {
  $("#mapping-status").textContent = "";
  updateMappingControls();
  dialog.showModal();
}
$("#review-options").addEventListener("click", openOptions);
$("#settings").addEventListener("click", openOptions);
$("#quiet-motion").addEventListener("change", (event) => document.body.classList.toggle("quiet-motion", event.target.checked));
$("#backdrop").addEventListener("change", (event) => { $("#stage").dataset.backdrop = event.target.value; });
$("#scene").addEventListener("change", () => { resetMapping(); if (panel.hidden) openPanel(); });
$("#reset").addEventListener("click", () => { resetMapping(); $("#mapping-status").textContent = "示例键位已重置。"; });
$("#move").addEventListener("click", () => {
  if (!moveApp($("#move-source").value, $("#move-target").value)) $("#mapping-status").textContent = "请选择不同的目标按键。";
});
$("#dismiss").addEventListener("click", () => { $("#activation-result").hidden = true; closePanel(); });
$("#reopen").addEventListener("click", openPanel);
$("#restore-apps").addEventListener("click", () => { $("#scene").value = "normal"; resetMapping(); });
const materials = { flow: "纹彩 · 流纹", tide: "纹彩 · 叠浪", cloud: "纹彩 · 云锦" };
function patternSource(material) {
  const suffix = material === "tide" && document.body.dataset.tone === "dark" ? "-dark" : "";
  return `assets/${material}${suffix}.png`;
}
function updatePatterns() {
  for (const pattern of keyboard.querySelectorAll(".key-pattern")) pattern.src = patternSource(document.body.dataset.material);
  for (const sample of document.querySelectorAll("[data-preview-material]")) sample.querySelector(".key-pattern").src = patternSource(sample.dataset.previewMaterial);
}
function setMaterial(material, updateURL = true) {
  const value = Object.hasOwn(materials, material) ? material : "flow";
  document.body.dataset.material = value;
  $("#material-label").textContent = materials[value];
  updatePatterns();
  for (const button of document.querySelectorAll(".material-options button")) {
    button.setAttribute("aria-pressed", String(button.dataset.material === value));
  }
  if (updateURL) {
    const url = new URL(location.href);
    url.searchParams.set("material", value);
    history.replaceState(null, "", url);
  }
}
for (const button of document.querySelectorAll(".material-options button")) {
  button.addEventListener("click", () => setMaterial(button.dataset.material));
}
setMaterial(new URL(location.href).searchParams.get("material"), false);
function setTone(tone, updateURL = true) {
  const value = tone === "dark" ? "dark" : "light";
  document.body.dataset.tone = value;
  updatePatterns();
  for (const button of document.querySelectorAll(".tone-options button")) button.setAttribute("aria-pressed", String(button.dataset.tone === value));
  if (updateURL) {
    const url = new URL(location.href);
    url.searchParams.set("tone", value);
    history.replaceState(null, "", url);
  }
}
for (const button of document.querySelectorAll(".tone-options button")) button.addEventListener("click", () => setTone(button.dataset.tone));
setTone(new URL(location.href).searchParams.get("tone"), false);
resetMapping();
lucide.createIcons();

$("#material-closeup").addEventListener("click", () => $("#material-dialog").showModal());
for (const button of document.querySelectorAll("[data-preview-material]")) {
  button.addEventListener("click", () => {
    setMaterial(button.dataset.previewMaterial);
    $("#material-dialog").close();
  });
}
