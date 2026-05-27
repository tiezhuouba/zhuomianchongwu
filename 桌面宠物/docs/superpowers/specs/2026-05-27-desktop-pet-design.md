# 桌面宠物 — 设计文档

## 概述

一个基于 WPF 的 Windows 桌面宠物应用。二次元 Q 版原创角色，在桌面上自由活动，支持点击互动、拖拽移动和对话气泡。

## 技术栈

| 项 | 选择 |
|------|------|
| 语言 | C# |
| 框架 | WPF (.NET 8) |
| 渲染 | Image 控件 + Transform 动画 + 可选帧序列 |
| 动画 | Storyboard / DoubleAnimation + 代码驱动 Transform |

## 角色设定

- 风格：二次元 Q 版原创角色
- 外观：深色头发、戴墨镜、银灰+黑色系服装、修长体型
- 参考图：`超级尼斯湖/角色素材/c312b043a0ce50d3d44a2ca81df020ab.jpg`

## 窗口行为

| 属性 | 值 | 说明 |
|------|-----|------|
| WindowStyle | None | 无标题栏、无边框 |
| AllowsTransparency | True | 窗口可透明 |
| Background | Transparent | 背景完全透明 |
| Topmost | True | 始终置顶 |
| ShowInTaskbar | False | 不显示在任务栏 |
| ResizeMode | NoResize | 不可调整大小 |
| 命中测试 | 像素级 | 只有角色非透明像素响应点击，透明区域穿透到桌面 |

## 系统托盘

右下角托盘常驻图标，右键菜单：

- 显示/隐藏宠物
- 锁定位置（禁止拖拽）
- 退出

## 项目结构

```
DesktopPet/
├── App.xaml / App.xaml.cs
├── MainWindow.xaml / MainWindow.xaml.cs
├── Models/
│   ├── PetState.cs          # 状态枚举
│   ├── PetConfig.cs          # 宠物配置
│   └── DialogueData.cs       # 台词数据
├── Views/
│   ├── PetView.xaml/.cs      # 角色渲染控件
│   └── BubbleView.xaml/.cs   # 对话气泡控件
├── Controllers/
│   ├── AnimationController.cs   # 动画控制
│   ├── PetBehavior.cs           # 行为状态机
│   └── InteractionHandler.cs    # 点击/拖拽交互
└── Assets/
    └── Animations/              # 帧动画素材（按需添加）
        ├── idle/
        ├── walk/
        ├── react/
        ├── reading/
        ├── fishing/
        └── sleep/
```

## 架构分层

```
Views (PetView / BubbleView)
  ↑ 数据绑定
Controllers (Behavior / Animation / Interaction)
  ↑ 读取配置
Models (PetState / PetConfig / DialogueData)
```

- **Models**：纯数据，无逻辑
- **Controllers**：状态机、动画调度、交互处理
- **Views**：WPF 控件，绑定 Controller 输出的状态

## 状态机

### 状态列表

| 状态 | 说明 |
|------|------|
| Idle | 默认待机，缓慢上下浮动 + 呼吸缩放 |
| Walk | 随机方向短距离移动，颠簸摇摆 |
| React | 被点击后的弹跳反应 + 对话气泡 |
| Drag | 跟随鼠标拖拽，微微倾斜 |
| Reading | 坐下看《毛泽东选集》 |
| Fishing | 海边路亚钓鲨鱼（4 阶段子序列） |
| DrinkRemind | 提醒喝水，举起水杯 + 提示气泡 |
| Sleep | 长时间无互动后趴下睡觉 |

### 转换规则

| 当前 | 触发条件 | 目标 |
|------|----------|------|
| Idle | 每 5 分钟随机：Walk / Reading / Fishing | Walk / Reading / Fishing |
| Idle | 每 1 小时 | DrinkRemind |
| Idle | 被点击 | React |
| Idle | 被拖拽 | Drag |
| Idle | 15 分钟无互动 | Sleep |
| Walk | 到达目标位置 | Idle |
| Walk | 被点击/拖拽 | React / Drag |
| React | 动画播完 | Idle |
| Drag | 鼠标释放 | Idle |
| Reading | 动画播完 / 点击打断 | Idle |
| Fishing | 完整动画播完 / 点击打断 | Idle |
| Sleep | 点击唤醒 | Idle |
| DrinkRemind | 动画播完 / 点击关闭 | Idle |

- 点击互动会**重置** 15 分钟睡眠倒计时
- 5 分钟定时器和 1 小时定时器独立运行，不受互动影响

### 钓鱼子状态机

1. **Cast 抛竿**：举起路亚竿，弧线抛出
2. **Wait 等待**：鱼漂浮动，2~5 秒随机等待
3. **Fight 搏斗**：竿弯、拉扯拉锯 3 回合
4. **Land 收获**：鲨鱼跃出水面，角色震惊

## 动画方案（混合模式）

- **程序动画**（Idle/Walk/React/Drag/Sleep）：用 WPF Transform 实现呼吸、弹跳、摇摆、漂浮
- **帧动画**（Reading/Fishing）：关键场景使用 PNG 序列帧，通过定时切换 Image.Source 播放

### 各状态动画详情

| 状态 | 动画方式 | 表现 |
|------|----------|------|
| Idle | TranslateTransform Y轴 ±3px + ScaleTransform 1.02x | 呼吸起伏 |
| Walk | TranslateTransform 颠簸 + RotateTransform 摇摆 | 走路摇摆 |
| React | ScaleTransform 1.0→1.15→1.0 弹跳 | 被点反应 |
| Drag | RotateTransform 微倾斜 + TranslateTransform | 被拎起 |
| Reading | 帧序列（坐下 + 翻页） | 看毛选 |
| Fishing | 帧序列（抛竿→等待→搏斗→收获） | 钓鲨鱼 |
| Sleep | TranslateTransform 慢起伏 + Zzz 飘出 | 睡觉 |
| DrinkRemind | 举起水杯 + 水滴闪烁 + 提示气泡 | 喝水提醒 |

## 对话气泡系统

- 样式：白色圆角气泡 + 三角尾巴，淡入上浮，3 秒后自动消失
- 技术：Canvas 叠加层 + DoubleAnimation（Opacity + TranslateTransform）
- 字体：微软雅黑 12px
- 同一时间只显示一个气泡，新气泡替换旧气泡

### 台词库

| 场景 | 台词（逗号分隔，随机抽一条） |
|------|------|
| 点击反应 | 干嘛！,别乱点,有事说事,再点我生气了,很痒诶,哼！ |
| 连续点击 | ？？？,你有完没完,我要走了,手不累吗,别戳了！ |
| 看书 | 好好学习，天天向上,为人民服务,实践是检验真理的唯一标准,星星之火可以燎原 |
| 钓鱼-抛竿 | 今天运气不错,看我的,走你！ |
| 钓鱼-搏斗 | 来了！大家伙！,力气好大！,别跑！,这是什么东西... |
| 钓鱼-收获 | 卧槽鲨鱼？？,这合理吗,今晚加餐！,溜了溜了... |
| 拖拽 | 放我下来！,你要带我去哪,我自己会走,飞起来了！ |
| 睡觉 | （Zzz 动画飘出） |
| 喝水提醒 | 该喝水了！,起来喝杯水吧,补充水分时间到,休息一下喝口水,别等渴了再喝 |

## 关键 NuGet 依赖

- 无外部依赖，仅使用 .NET 8 自带的 WPF 框架

## 不考虑

- 养成系统（饥饿/心情/经验值）
- 多宠物同时存在
- 语音交互
- 窗口吸附屏幕边缘
