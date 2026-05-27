$json = Get-Content 'C:/Users/林俊龙/cc学习/.superpowers/brainstorm/1329-1779858595/content/frames_b64.json' -Raw | ConvertFrom-Json
$b64 = @{}
$json.PSObject.Properties | ForEach-Object { $b64[$_.Name] = $_.Value }

$html = @'
<!DOCTYPE html><html><head><meta charset="utf-8"><title>动画帧预览</title>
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
<div class="stats"><span>总帧数: <b>62</b></span><span>总状态: <b>8</b></span><span>角色: <b>151×200</b></span><span>帧尺寸: <b>271×320</b></span></div>
'@

$states = @(
  @{id='idle';title='Idle 待机';info='4帧 · 呼吸浮动 · 循环';frames=4;fps=2},
  @{id='walk';title='Walk 行走';info='8帧 · 颠簸摇摆 · 循环';frames=8;fps=6},
  @{id='react';title='React 反应';info='6帧 · 弹跳缩放 · 单次';frames=6;fps=8},
  @{id='drag';title='Drag 拖拽';info='4帧 · 轻微倾斜 · 循环';frames=4;fps=3},
  @{id='reading';title='Reading 看书';info='6帧 · 坐下看毛选 · 循环';frames=6;fps=2}
)

foreach ($s in $states) {
  $imgData = $b64[$s.id]
  $html += "<div class='section'><h3>$($s.title)</h3><p class='info'>$($s.info)</p><canvas id='cv-$($s.id)' data-b64='$imgData' data-frames='$($s.frames)' data-fps='$($s.fps)'></canvas></div>`n"
}

# Fishing
$html += "<div class='section'><h3>Fishing 钓鱼</h3><p class='info'>22帧 · 4阶段: 抛竿→等待→搏斗→鲨鱼</p><div class='fish-row'>`n"
$fish = @(
  @{id='fish_cast';title='① Cast 抛竿';frames=4;fps=4},
  @{id='fish_wait';title='② Wait 等待';frames=4;fps=2},
  @{id='fish_fight';title='③ Fight 搏斗';frames=8;fps=6},
  @{id='fish_land';title='④ Land 鲨鱼';frames=6;fps=5}
)
foreach ($f in $fish) {
  $imgData = $b64[$f.id]
  $html += "<div class='section'><h3>$($f.title)</h3><canvas id='cv-$($f.id)' data-b64='$imgData' data-frames='$($f.frames)' data-fps='$($f.fps)'></canvas></div>`n"
}
$html += '</div></div>'

# Remaining
$rest = @(
  @{id='drink';title='DrinkRemind 喝水';info='6帧 · 举手喝水 · 循环';frames=6;fps=3},
  @{id='sleep';title='Sleep 睡觉';info='6帧 · 侧躺+Zzz · 循环';frames=6;fps=2}
)
foreach ($s in $rest) {
  $imgData = $b64[$s.id]
  $html += "<div class='section'><h3>$($s.title)</h3><p class='info'>$($s.info)</p><canvas id='cv-$($s.id)' data-b64='$imgData' data-frames='$($s.frames)' data-fps='$($s.fps)'></canvas></div>`n"
}

$html += @'
<script>
document.querySelectorAll('canvas').forEach(function(c){
  var img=new Image();
  img.onload=function(){
    var f=parseInt(c.dataset.frames),fps=parseFloat(c.dataset.fps),w=img.width/f,h=img.height,ctx=c.getContext('2d'),cur=0;
    c.width=w;c.height=h;
    setInterval(function(){ctx.clearRect(0,0,w,h);ctx.drawImage(img,cur*w,0,w,h,0,0,w,h);cur=(cur+1)%f},1000/fps);
  };
  img.src=c.dataset.b64;
});
</script></body></html>
'@

$outPath = 'C:/Users/林俊龙/cc学习/.superpowers/brainstorm/1329-1779858595/content/frames-preview-v2.html'
[System.IO.File]::WriteAllText($outPath, $html, [System.Text.Encoding]::UTF8)
Write-Output "HTML saved: $outPath"
Write-Output "Size: $($html.Length) chars"
