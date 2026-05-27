const fs = require('fs');
const path = require('path');

let raw = fs.readFileSync(
  'C:/Users/林俊龙/cc学习/.superpowers/brainstorm/1329-1779858595/content/frames_b64.json',
  'utf-8'
);
// strip BOM
if (raw.charCodeAt(0) === 0xFEFF) raw = raw.slice(1);
const b64 = JSON.parse(raw);

const states = [
  { id: 'idle', title: '😐 Idle 待机', info: '4帧 · 呼吸浮动 · 循环', fps: 2 },
  { id: 'walk', title: '🚶 Walk 行走', info: '8帧 · 颠簸摇摆 · 循环', fps: 6 },
  { id: 'react', title: '😆 React 反应', info: '6帧 · 弹跳缩放 · 单次', fps: 8 },
  { id: 'drag', title: '✋ Drag 拖拽', info: '4帧 · 轻微倾斜 · 循环', fps: 3 },
  { id: 'reading', title: '📖 Reading 看书', info: '6帧 · 坐下看毛选 · 循环', fps: 2 },
];

const fish = [
  { id: 'fish_cast', title: '① Cast 抛竿', fps: 4 },
  { id: 'fish_wait', title: '② Wait 等待', fps: 2 },
  { id: 'fish_fight', title: '③ Fight 搏斗', fps: 6 },
  { id: 'fish_land', title: '④ Land 鲨鱼', fps: 5 },
];

const rest = [
  { id: 'drink', title: '💧 DrinkRemind 喝水', info: '6帧 · 举手喝水 · 循环', fps: 3 },
  { id: 'sleep', title: '💤 Sleep 睡觉', info: '6帧 · 侧躺+Zzz · 循环', fps: 2 },
];

function makeCanvas(id, data, frames, fps) {
  return `<canvas id="cv-${id}" data-b64="${data}" data-frames="${frames}" data-fps="${fps}"></canvas>`;
}

function makeSection(title, info, canvas) {
  return `<div class="section"><h3>${title}</h3><p class="info">${info}</p>${canvas}</div>`;
}

let sections = '';
for (const s of states) {
  sections += makeSection(s.title, s.info, makeCanvas(s.id, b64[s.id], 4, s.fps));
}

// Fishing
let fishCanvases = '';
for (const f of fish) {
  fishCanvases += `<div class="section"><h3>${f.title}</h3>${makeCanvas(f.id, b64[f.id], 4, f.fps)}</div>`;
}
sections += `<div class="section"><h3>🎣 Fishing 钓鱼</h3><p class="info">22帧 · 4阶段</p><div class="fish-row">${fishCanvases}</div></div>`;

for (const s of rest) {
  sections += makeSection(s.title, s.info, makeCanvas(s.id, b64[s.id], 6, s.fps));
}

const html = `<!DOCTYPE html><html><head><meta charset="utf-8"><title>动画帧预览</title>
<style>
body{font-family:"Microsoft YaHei",sans-serif;max-width:900px;margin:0 auto;padding:16px;background:#f5f5f5}
h2{margin:0 0 4px;font-size:18px}
.sub{color:#888;font-size:12px;margin-bottom:20px}
.section{margin-bottom:24px;background:white;border-radius:10px;padding:14px;box-shadow:0 1px 3px rgba(0,0,0,0.08)}
.section h3{margin:0 0 4px;font-size:15px}
.section .info{font-size:11px;color:#999;margin-bottom:8px}
canvas{display:block;border-radius:6px;background:repeating-linear-gradient(0deg,transparent,transparent 10px,rgba(0,0,0,0.02)10px,rgba(0,0,0,0.02)11px);max-width:100%}
.stats{display:flex;gap:16px;flex-wrap:wrap;margin-bottom:16px;font-size:13px;background:#e8f0fe;padding:10px 16px;border-radius:8px}
.stats b{color:#2980b9}
.fish-row{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.fish-row .section{margin-bottom:0}
</style></head><body>
<h2>全部动画帧预览</h2>
<p class="sub">62帧 · 8种状态 · 程序生成的角色动作帧</p>
<div class="stats"><span>总帧数: <b>62</b></span><span>状态: <b>8</b></span><span>角色: <b>151×200</b></span><span>帧尺寸: <b>271×320</b></span></div>
${sections}
<script>
document.querySelectorAll("canvas").forEach(function(c){
  var img=new Image();
  img.onload=function(){
    var f=parseInt(c.dataset.frames),fps=parseFloat(c.dataset.fps),
      w=img.width/f,h=img.height,ctx=c.getContext("2d"),cur=0;
    c.width=w;c.height=h;
    setInterval(function(){
      ctx.clearRect(0,0,w,h);
      ctx.drawImage(img,cur*w,0,w,h,0,0,w,h);
      cur=(cur+1)%f;
    },1000/fps);
  };
  img.src=c.dataset.b64;
});
</script></body></html>`;

fs.writeFileSync(
  'C:/Users/林俊龙/cc学习/.superpowers/brainstorm/1329-1779858595/content/frames-preview-v2.html',
  html,
  'utf-8'
);
console.log('HTML saved, size:', html.length, 'chars');
