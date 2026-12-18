"use strict";

const test = window.actionTest;
const byId = id => document.getElementById(id);
const video = byId("clip");
const markSurface = byId("mark-surface");
const stage = byId("stage");
const choices = byId("choices");
const seek = byId("seek");
const question = byId("question");
const answers = new Map();
const clips = test.clips.slice();
const session = Array.from(crypto.getRandomValues(new Uint8Array(12)), byte => byte.toString(16).padStart(2, "0")).join("");

for (let i = clips.length - 1; i > 0; i--) {
  const j = Math.floor(Math.random() * (i + 1));
  [clips[i], clips[j]] = [clips[j], clips[i]];
}

let index = 0;
let cursor = {x: 0.5, y: 0.5};
const current = () => clips[index];
const ready = () => Number.isFinite(video.duration) && video.readyState >= HTMLMediaElement.HAVE_METADATA;
const visibleFrame = () => video.readyState >= HTMLMediaElement.HAVE_CURRENT_DATA && !video.seeking;
const clamp = (number, minimum, maximum) => Math.min(maximum, Math.max(minimum, number));
const formatSeconds = number => number.toFixed(2);

for (const choice of test.choices) {
  const button = document.createElement("button");
  button.type = "button";
  button.textContent = choice.label;
  button.dataset.value = choice.value;
  button.addEventListener("click", () => save({status: "answer", value: choice.value}));
  choices.append(button);
}

function displaySize() {
  const rect = stage.getBoundingClientRect();
  return [Math.round(rect.width * window.devicePixelRatio), Math.round(rect.height * window.devicePixelRatio)];
}

function updateScale() {
  document.querySelector("main").style.setProperty("--native-width", `${test.width / window.devicePixelRatio}px`);
  const [width, height] = displaySize();
  byId("scale").textContent = width >= test.width - 1 && height >= test.height - 1
    ? "原尺寸"
    : `${Math.round(100 * width / test.width)}% · 可放大窗口`;
}

function showPoint(element, point) {
  element.hidden = !point;
  if (point) {
    element.style.left = `${point.x * 100}%`;
    element.style.top = `${point.y * 100}%`;
  }
}

function renderTime() {
  const loaded = ready();
  const paused = video.paused;
  const answer = answers.get(current().id);
  const pointQuestion = current().kind === "point";
  const selectedPoint = pointQuestion && paused && answer?.status === "answer"
    && Math.abs(answer.seconds - video.currentTime) <= 1 / test.fps ? answer : null;
  byId("play").textContent = paused ? "播放" : "暂停";
  byId("play").disabled = !loaded;
  byId("back-frame").disabled = !loaded;
  byId("forward-frame").disabled = !loaded;
  byId("mark-time").disabled = !visibleFrame();
  byId("unsure").disabled = !visibleFrame();
  for (const button of choices.children) button.disabled = !visibleFrame();
  seek.disabled = !loaded;
  seek.max = loaded ? video.duration : 0;
  seek.value = loaded ? video.currentTime : 0;
  byId("clock").textContent = `${formatSeconds(loaded ? video.currentTime : 0)} / ${formatSeconds(loaded ? video.duration : 0)} 秒`;
  markSurface.hidden = !visibleFrame() || !pointQuestion || !paused;
  showPoint(byId("marker"), markSurface.hidden ? null : selectedPoint);
  showPoint(byId("crosshair"), !markSurface.hidden && markSurface.matches(":focus-visible") ? cursor : null);
}

function renderAnswer() {
  const {id, kind} = current();
  const answer = answers.get(id);
  choices.hidden = kind !== "form";
  byId("point-help").hidden = kind !== "point";
  byId("mark-time").hidden = kind !== "time";
  for (const button of choices.children) {
    button.setAttribute("aria-pressed", String(answer?.value === button.dataset.value));
  }
  byId("unsure").setAttribute("aria-pressed", String(answer?.status === "unsure"));
  let status = "等待作答";
  if (answer?.status === "unsure") status = "已记录为看不准";
  if (answer?.status === "answer") {
    if (kind === "form") status = `已选择 ${test.choices.find(choice => choice.value === answer.value).label}`;
    else status = `已标记 ${formatSeconds(answer.seconds)} 秒`;
  }
  byId("answer-status").textContent = status;
  byId("progress").textContent = `第 ${index + 1} / ${clips.length} 段 · 已答 ${answers.size}`;
  byId("download").disabled = answers.size !== clips.length;
  renderTime();
}

function save(answer) {
  if (!visibleFrame()) return;
  answers.set(current().id, {...answer, display: displaySize()});
  renderAnswer();
}

function loadClip(moveFocus) {
  const clip = current();
  question.textContent = clip.prompt;
  byId("media-error").hidden = true;
  byId("previous").disabled = index === 0;
  byId("next").disabled = index === clips.length - 1;
  cursor = {x: 0.5, y: 0.5};
  video.pause();
  video.src = clip.file;
  video.muted = true;
  video.playbackRate = 1;
  video.load();
  renderAnswer();
  if (moveFocus) question.focus({preventScroll: true});
}

function stepFrame(direction) {
  if (!ready()) return;
  video.pause();
  const frame = Math.floor(video.currentTime * test.fps + 0.001);
  const lastFrame = Math.round(video.duration * test.fps) - 1;
  video.currentTime = (clamp(frame + direction, 0, lastFrame) + 0.1) / test.fps;
}

byId("play").addEventListener("click", async () => {
  if (!video.paused) {
    video.pause();
    return;
  }
  if (video.ended) video.currentTime = 0;
  try {
    await video.play();
  } catch (error) {
    if (error.name !== "AbortError") byId("media-error").hidden = false;
  }
});
byId("back-frame").addEventListener("click", () => stepFrame(-1));
byId("forward-frame").addEventListener("click", () => stepFrame(1));
seek.addEventListener("input", () => {
  video.pause();
  video.currentTime = Number(seek.value);
});
byId("mark-time").addEventListener("click", () => {
  video.pause();
  save({status: "answer", seconds: video.currentTime});
});
byId("unsure").addEventListener("click", () => save({status: "unsure"}));
markSurface.addEventListener("click", event => {
  const rect = stage.getBoundingClientRect();
  const point = event.detail
    ? {x: clamp((event.clientX - rect.left) / rect.width, 0, 1), y: clamp((event.clientY - rect.top) / rect.height, 0, 1)}
    : cursor;
  save({status: "answer", ...point, seconds: video.currentTime});
});
markSurface.addEventListener("keydown", event => {
  const step = event.shiftKey ? 0.025 : 0.005;
  const offsets = {ArrowLeft: [-step, 0], ArrowRight: [step, 0], ArrowUp: [0, -step], ArrowDown: [0, step]};
  const offset = offsets[event.key];
  if (!offset) return;
  event.preventDefault();
  cursor = {x: clamp(cursor.x + offset[0], 0, 1), y: clamp(cursor.y + offset[1], 0, 1)};
  showPoint(byId("crosshair"), cursor);
});
markSurface.addEventListener("focus", renderTime);
markSurface.addEventListener("blur", renderTime);

byId("previous").addEventListener("click", () => {
  index--;
  loadClip(true);
});
byId("next").addEventListener("click", () => {
  index++;
  loadClip(true);
});
byId("download").addEventListener("click", () => {
  if (answers.size !== clips.length) return;
  const response = {
    schema: 1,
    bundle: test.id,
    session,
    order: clips.map(clip => clip.id),
    answers: Object.fromEntries(answers)
  };
  const blob = new Blob([JSON.stringify(response, null, 2) + "\n"], {type: "application/json"});
  const link = document.createElement("a");
  link.href = URL.createObjectURL(blob);
  link.download = `strawhat-response-${session}.json`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 30000);
});
for (const event of ["loadedmetadata", "loadeddata", "timeupdate", "seeking", "seeked", "play", "pause", "ended", "emptied"]) {
  video.addEventListener(event, renderTime);
}
video.addEventListener("error", () => {
  byId("media-error").hidden = false;
  renderTime();
});
window.addEventListener("resize", updateScale);
updateScale();
loadClip(false);
