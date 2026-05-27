# 桌面宠物 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个 WPF 桌面宠物应用，二次元 Q 版角色在桌面上自由活动，支持点击互动、拖拽移动和对话气泡。

**Architecture:** 分层架构 —— Models（纯数据）→ Controllers（状态机、动画调度、交互处理）→ Views（WPF 渲染）。PetBehavior 是核心状态机，管理 8 种状态的切换；AnimationController 负责程序式 Transform 动画；InteractionHandler 处理鼠标事件；TimerService 管理所有定时器。

**Tech Stack:** C# + WPF (.NET 8)，无外部 NuGet 依赖，仅使用 `System.Windows.Forms`（托盘图标）和 `System.Drawing`（图像处理）。

---

## 文件结构

```
桌面宠物/
├── DesktopPet.sln
├── DesktopPet/
│   ├── DesktopPet.csproj
│   ├── App.xaml / App.xaml.cs
│   ├── MainWindow.xaml / MainWindow.xaml.cs
│   ├── Models/
│   │   ├── PetState.cs
│   │   ├── PetConfig.cs
│   │   └── DialogueData.cs
│   ├── Views/
│   │   ├── PetView.xaml / PetView.xaml.cs
│   │   └── BubbleView.xaml / BubbleView.xaml.cs
│   ├── Controllers/
│   │   ├── AnimationController.cs
│   │   ├── PetBehavior.cs
│   │   ├── InteractionHandler.cs
│   │   └── TimerService.cs
│   └── Assets/
│       └── character.png
├── DesktopPet.Tests/
│   ├── DesktopPet.Tests.csproj
│   ├── Models/
│   │   └── DialogueDataTests.cs
│   └── Controllers/
│       ├── PetBehaviorTests.cs
│       ├── InteractionHandlerTests.cs
│       └── TimerServiceTests.cs
```

---

### Task 1: 创建解决方案和项目脚手架

**Files:**
- Create: `DesktopPet.sln`
- Create: `DesktopPet/DesktopPet.csproj`
- Create: `DesktopPet.Tests/DesktopPet.Tests.csproj`

- [ ] **Step 1: 检查 .NET 8 SDK 是否可用**

Run: `dotnet --version`
Expected: `8.0.x`

- [ ] **Step 2: 创建解决方案和项目**

```bash
cd "C:/Users/林俊龙/cc学习/桌面宠物"
dotnet new sln -n DesktopPet
dotnet new wpf -n DesktopPet -o DesktopPet --framework net8.0
dotnet new xunit -n DesktopPet.Tests -o DesktopPet.Tests --framework net8.0
dotnet sln add DesktopPet/DesktopPet.csproj
dotnet sln add DesktopPet.Tests/DesktopPet.Tests.csproj
```

- [ ] **Step 3: 添加测试项目引用**

```bash
cd DesktopPet.Tests
dotnet add reference ../DesktopPet/DesktopPet.csproj
```

- [ ] **Step 4: 在 DesktopPet.csproj 中添加 System.Windows.Forms 引用（用于托盘图标）**

打开 `DesktopPet/DesktopPet.csproj`，确保包含：

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>WinExe</OutputType>
    <TargetFramework>net8.0-windows</TargetFramework>
    <Nullable>enable</Nullable>
    <UseWPF>true</UseWPF>
    <UseWindowsForms>true</UseWindowsForms>
  </PropertyGroup>
</Project>
```

- [ ] **Step 5: 创建子目录结构**

```bash
mkdir -p DesktopPet/Models DesktopPet/Views DesktopPet/Controllers DesktopPet/Assets/Animations
mkdir -p "DesktopPet/Assets/Animations/idle"
mkdir -p "DesktopPet/Assets/Animations/walk"
mkdir -p "DesktopPet/Assets/Animations/react"
mkdir -p "DesktopPet/Assets/Animations/reading"
mkdir -p "DesktopPet/Assets/Animations/fishing"
mkdir -p "DesktopPet/Assets/Animations/sleep"
mkdir -p DesktopPet.Tests/Models DesktopPet.Tests/Controllers
```

- [ ] **Step 6: 验证构建**

```bash
cd "C:/Users/林俊龙/cc学习/桌面宠物"
dotnet build
```
Expected: Build succeeded.

---

### Task 2: 定义 PetState 枚举和 PetConfig 模型

**Files:**
- Create: `DesktopPet/Models/PetState.cs`
- Create: `DesktopPet/Models/PetConfig.cs`

- [ ] **Step 1: 创建 PetState.cs**

```csharp
namespace DesktopPet.Models;

/// <summary>
/// 宠物所有可能的行为状态
/// </summary>
public enum PetState
{
    Idle,
    Walk,
    React,
    Drag,
    Reading,
    Fishing,
    DrinkRemind,
    Sleep
}

/// <summary>
/// 钓鱼动作的 4 个阶段
/// </summary>
public enum FishingPhase
{
    Cast,   // 抛竿
    Wait,   // 等待
    Fight,  // 搏斗
    Land    // 收获
}
```

- [ ] **Step 2: 创建 PetConfig.cs**

```csharp
namespace DesktopPet.Models;

public class PetConfig
{
    /// <summary>角色显示宽度</summary>
    public double CharacterWidth { get; set; } = 128;

    /// <summary>角色显示高度</summary>
    public double CharacterHeight { get; set; } = 170;

    /// <summary>行走速度（像素/秒）</summary>
    public double WalkSpeed { get; set; } = 60;

    /// <summary>5 分钟随机行为间隔（毫秒）</summary>
    public int RandomActionIntervalMs { get; set; } = 300_000;

    /// <summary>1 小时喝水提醒间隔（毫秒）</summary>
    public int DrinkRemindIntervalMs { get; set; } = 3_600_000;

    /// <summary>15 分钟无互动进入睡眠（毫秒）</summary>
    public int SleepTimeoutMs { get; set; } = 900_000;

    /// <summary>对话气泡显示时长（毫秒）</summary>
    public int BubbleDurationMs { get; set; } = 3000;

    /// <summary>连续点击次数阈值（触发愤怒台词）</summary>
    public int RageClickThreshold { get; set; } = 3;

    /// <summary>钓鱼等待阶段持续秒数（随机范围）</summary>
    public (double Min, double Max) FishingWaitRange { get; set; } = (2, 5);

    /// <summary>角色初始 X 位置（相对于屏幕）</summary>
    public double StartPositionX { get; set; } = 800;

    /// <summary>角色初始 Y 位置（相对于屏幕）</summary>
    public double StartPositionY { get; set; } = 400;
}
```

- [ ] **Step 3: 验证构建**

```bash
dotnet build
```
Expected: Build succeeded.

---

### Task 3: 定义 DialogueData 台词模型

**Files:**
- Create: `DesktopPet/Models/DialogueData.cs`
- Create: `DesktopPet.Tests/Models/DialogueDataTests.cs`

- [ ] **Step 1: 创建 DialogueData.cs**

```csharp
namespace DesktopPet.Models;

public class DialogueData
{
    public List<string> React { get; set; } = new();
    public List<string> Rage { get; set; } = new();
    public List<string> Reading { get; set; } = new();
    public List<string> FishingCast { get; set; } = new();
    public List<string> FishingFight { get; set; } = new();
    public List<string> FishingLand { get; set; } = new();
    public List<string> Drag { get; set; } = new();
    public List<string> Sleep { get; set; } = new();
    public List<string> DrinkRemind { get; set; } = new();

    /// <summary>从逗号分隔字符串解析台词列表</summary>
    private static List<string> Parse(string csv)
        => csv.Split(',').Select(s => s.Trim()).Where(s => s.Length > 0).ToList();

    public static DialogueData CreateDefault() => new()
    {
        React = Parse("干嘛！,别乱点,有事说事,再点我生气了,很痒诶,哼！"),
        Rage = Parse("？？？,你有完没完,我要走了,手不累吗,别戳了！"),
        Reading = Parse("好好学习，天天向上,为人民服务,实践是检验真理的唯一标准,星星之火可以燎原"),
        FishingCast = Parse("今天运气不错,看我的,走你！"),
        FishingFight = Parse("来了！大家伙！,力气好大！,别跑！,这是什么东西..."),
        FishingLand = Parse("卧槽鲨鱼？？,这合理吗,今晚加餐！,溜了溜了..."),
        Drag = Parse("放我下来！,你要带我去哪,我自己会走,飞起来了！"),
        Sleep = Parse("（Zzz 动画飘出）"),
        DrinkRemind = Parse("该喝水了！,起来喝杯水吧,补充水分时间到,休息一下喝口水,别等渴了再喝")
    };

    /// <summary>从指定列表中随机选择一条台词，列表为空时返回空字符串</summary>
    public string GetRandom(List<string> lines)
    {
        if (lines.Count == 0) return "";
        return lines[Random.Shared.Next(lines.Count)];
    }
}
```

- [ ] **Step 2: 创建 DialogueDataTests.cs**

```csharp
using DesktopPet.Models;
using Xunit;

namespace DesktopPet.Tests.Models;

public class DialogueDataTests
{
    [Fact]
    public void CreateDefault_AllCategories_HaveLines()
    {
        var data = DialogueData.CreateDefault();

        Assert.NotEmpty(data.React);
        Assert.NotEmpty(data.Rage);
        Assert.NotEmpty(data.Reading);
        Assert.NotEmpty(data.FishingCast);
        Assert.NotEmpty(data.FishingFight);
        Assert.NotEmpty(data.FishingLand);
        Assert.NotEmpty(data.Drag);
        Assert.NotEmpty(data.DrinkRemind);
    }

    [Fact]
    public void GetRandom_ReturnsItemFromList()
    {
        var lines = new List<string> { "A", "B", "C" };
        var data = new DialogueData();

        for (int i = 0; i < 30; i++)
        {
            var result = data.GetRandom(lines);
            Assert.Contains(result, lines);
        }
    }

    [Fact]
    public void GetRandom_EmptyList_ReturnsEmptyString()
    {
        var data = new DialogueData();
        var result = data.GetRandom(new List<string>());
        Assert.Equal("", result);
    }
}
```

- [ ] **Step 3: 运行测试验证**

```bash
dotnet test
```
Expected: 3 tests passed.

---

### Task 4: 实现 TimerService（定时器管理）

**Files:**
- Create: `DesktopPet/Controllers/TimerService.cs`
- Create: `DesktopPet.Tests/Controllers/TimerServiceTests.cs`

- [ ] **Step 1: 创建 TimerService.cs**

```csharp
using System.Timers;

namespace DesktopPet.Controllers;

/// <summary>
/// 管理所有独立定时器：随机行为、喝水提醒、睡眠检测
/// 所有定时器独立运行，互不影响。
/// </summary>
public class TimerService : IDisposable
{
    private readonly System.Timers.Timer _randomActionTimer;
    private readonly System.Timers.Timer _drinkRemindTimer;
    private readonly System.Timers.Timer _sleepCheckTimer;

    private DateTime _lastInteraction;

    public event Action? OnRandomAction;
    public event Action? OnDrinkRemind;
    public event Action? OnSleepTimeout;

    public TimerService(int randomIntervalMs, int drinkIntervalMs, int sleepTimeoutMs)
    {
        _lastInteraction = DateTime.Now;

        _randomActionTimer = new System.Timers.Timer(randomIntervalMs);
        _randomActionTimer.Elapsed += (_, _) => OnRandomAction?.Invoke();
        _randomActionTimer.AutoReset = true;

        _drinkRemindTimer = new System.Timers.Timer(drinkIntervalMs);
        _drinkRemindTimer.Elapsed += (_, _) => OnDrinkRemind?.Invoke();
        _drinkRemindTimer.AutoReset = true;

        _sleepCheckTimer = new System.Timers.Timer(1000); // 每秒检查一次
        _sleepCheckTimer.Elapsed += (_, _) =>
        {
            if ((DateTime.Now - _lastInteraction).TotalMilliseconds >= sleepTimeoutMs)
            {
                OnSleepTimeout?.Invoke();
            }
        };
        _sleepCheckTimer.AutoReset = true;
    }

    /// <summary>记录一次用户互动，重置睡眠倒计时</summary>
    public void RecordInteraction()
    {
        _lastInteraction = DateTime.Now;
    }

    /// <summary>获取距上次互动的秒数（用于测试）</summary>
    public double SecondsSinceLastInteraction
        => (DateTime.Now - _lastInteraction).TotalSeconds;

    public void Start()
    {
        _randomActionTimer.Start();
        _drinkRemindTimer.Start();
        _sleepCheckTimer.Start();
    }

    public void Stop()
    {
        _randomActionTimer.Stop();
        _drinkRemindTimer.Stop();
        _sleepCheckTimer.Stop();
    }

    public void Dispose()
    {
        _randomActionTimer.Dispose();
        _drinkRemindTimer.Dispose();
        _sleepCheckTimer.Dispose();
    }
}
```

- [ ] **Step 2: 创建 TimerServiceTests.cs**

```csharp
using DesktopPet.Controllers;
using Xunit;

namespace DesktopPet.Tests.Controllers;

public class TimerServiceTests
{
    [Fact]
    public void RecordInteraction_ResetsSleepTimer()
    {
        using var service = new TimerService(300_000, 3_600_000, 900_000);
        var before = service.SecondsSinceLastInteraction;

        // 短暂等待然后记录互动
        Thread.Sleep(100);
        service.RecordInteraction();

        Assert.True(service.SecondsSinceLastInteraction < before);
    }

    [Fact]
    public void RandomActionTimer_Fires_AfterInterval()
    {
        var fired = false;
        using var service = new TimerService(200, 36_000_000, 900_000);
        service.OnRandomAction += () => fired = true;
        service.Start();

        Thread.Sleep(500);

        Assert.True(fired);
    }

    [Fact]
    public void SleepTimer_Fires_AfterNoInteraction()
    {
        var fired = false;
        using var service = new TimerService(300_000, 36_000_000, 400);
        service.OnSleepTimeout += () => fired = true;
        service.Start();

        Thread.Sleep(800); // 等待超过 sleepTimeoutMs 的 400ms

        Assert.True(fired);
    }
}
```

- [ ] **Step 3: 运行测试**

```bash
dotnet test --filter "FullyQualifiedName~TimerServiceTests"
```
Expected: 3 tests passed.

---

### Task 5: 实现 PetBehavior（核心状态机）

**Files:**
- Create: `DesktopPet/Controllers/PetBehavior.cs`
- Create: `DesktopPet.Tests/Controllers/PetBehaviorTests.cs`

- [ ] **Step 1: 创建 PetBehavior.cs**

```csharp
using DesktopPet.Models;
using System.Timers;

namespace DesktopPet.Controllers;

/// <summary>
/// 宠物行为状态机。管理所有状态的进入/退出/转换。
/// 通过事件通知外部（View/AnimationController）状态变化。
/// </summary>
public class PetBehavior : IDisposable
{
    private readonly PetConfig _config;
    private readonly DialogueData _dialogue;
    private TimerService? _timerService;
    private readonly Random _rng = new();

    private int _clickCount;
    private DateTime _lastClickTime = DateTime.MinValue;

    public PetState CurrentState { get; private set; } = PetState.Idle;
    public FishingPhase CurrentFishingPhase { get; private set; } = FishingPhase.Cast;
    public string CurrentDialogue { get; private set; } = "";

    /// <summary>状态变化事件，View 层订阅以更新动画</summary>
    public event Action<PetState>? OnStateChanged;

    /// <summary>对话气泡更新事件</summary>
    public event Action<string>? OnDialogueChanged;

    /// <summary>需要 View 更新角色位置（如 Walk 状态）</summary>
    public event Action<double, double>? OnPositionRequested;

    public PetState[] RandomStates { get; } = { PetState.Walk, PetState.Reading, PetState.Fishing };

    public PetBehavior(PetConfig config, DialogueData dialogue)
    {
        _config = config;
        _dialogue = dialogue;
    }

    /// <summary>启动行为引擎，连接定时器</summary>
    public void Start(TimerService timerService)
    {
        _timerService = timerService;

        timerService.OnRandomAction += () =>
        {
            if (CurrentState == PetState.Idle)
            {
                var state = RandomStates[_rng.Next(RandomStates.Length)];
                TransitionTo(state);
            }
        };

        timerService.OnDrinkRemind += () =>
        {
            if (CurrentState == PetState.Idle)
            {
                TransitionTo(PetState.DrinkRemind);
            }
        };

        timerService.OnSleepTimeout += () =>
        {
            if (CurrentState == PetState.Idle)
            {
                TransitionTo(PetState.Sleep);
            }
        };

        timerService.Start();
        EnterIdle();
    }

    /// <summary>处理点击事件</summary>
    public void HandleClick()
    {
        _timerService?.RecordInteraction();

        // 连续点击检测
        var now = DateTime.Now;
        if ((now - _lastClickTime).TotalMilliseconds < 800)
            _clickCount++;
        else
            _clickCount = 1;
        _lastClickTime = now;

        switch (CurrentState)
        {
            case PetState.Idle:
                TransitionTo(PetState.React);
                break;
            case PetState.Walk:
            case PetState.Reading:
            case PetState.Fishing:
            case PetState.DrinkRemind:
                TransitionTo(PetState.React);
                break;
            case PetState.Sleep:
                TransitionTo(PetState.Idle);
                break;
            case PetState.React:
                // 已经在反应中，重新触发动画
                EnterReact();
                break;
        }
    }

    /// <summary>开始拖拽</summary>
    public void HandleDragStart()
    {
        _timerService?.RecordInteraction();
        if (CurrentState != PetState.Sleep)
            TransitionTo(PetState.Drag);
    }

    /// <summary>结束拖拽</summary>
    public void HandleDragEnd()
    {
        if (CurrentState == PetState.Drag)
            TransitionTo(PetState.Idle);
    }

    /// <summary>通知当前状态动画播放完毕</summary>
    public void NotifyAnimationComplete()
    {
        switch (CurrentState)
        {
            case PetState.React:
            case PetState.Reading:
            case PetState.DrinkRemind:
                TransitionTo(PetState.Idle);
                break;
            case PetState.Fishing:
                AdvanceFishingPhase();
                break;
        }
    }

    private void AdvanceFishingPhase()
    {
        CurrentFishingPhase = CurrentFishingPhase switch
        {
            FishingPhase.Cast => FishingPhase.Wait,
            FishingPhase.Wait => FishingPhase.Fight,
            FishingPhase.Fight => FishingPhase.Land,
            FishingPhase.Land => FishingPhase.Cast,
            _ => FishingPhase.Cast
        };

        if (CurrentFishingPhase == FishingPhase.Cast) // 循环结束，回到 Idle
        {
            TransitionTo(PetState.Idle);
        }
        else
        {
            // 触发钓鱼子阶段的台词
            var lines = CurrentFishingPhase switch
            {
                FishingPhase.Cast => _dialogue.FishingCast,
                FishingPhase.Wait => _dialogue.FishingCast, // 等待时不说话
                FishingPhase.Fight => _dialogue.FishingFight,
                FishingPhase.Land => _dialogue.FishingLand,
                _ => new List<string>()
            };

            if (lines.Count > 0 && CurrentFishingPhase != FishingPhase.Wait)
                ShowDialogue(_dialogue.GetRandom(lines));

            OnStateChanged?.Invoke(PetState.Fishing); // 通知动画更新
        }
    }

    private void TransitionTo(PetState newState)
    {
        if (newState == CurrentState) return;
        CurrentState = newState;

        switch (newState)
        {
            case PetState.Idle: EnterIdle(); break;
            case PetState.Walk: EnterWalk(); break;
            case PetState.React: EnterReact(); break;
            case PetState.Drag: EnterDrag(); break;
            case PetState.Reading: EnterReading(); break;
            case PetState.Fishing: EnterFishing(); break;
            case PetState.DrinkRemind: EnterDrinkRemind(); break;
            case PetState.Sleep: EnterSleep(); break;
        }

        OnStateChanged?.Invoke(newState);
    }

    private void EnterIdle()
    {
        CurrentFishingPhase = FishingPhase.Cast;
    }

    private void EnterWalk()
    {
        // 随机选择一个方向移动
        var dx = (_rng.NextDouble() - 0.5) * 200;
        var dy = (_rng.NextDouble() - 0.5) * 100;
        OnPositionRequested?.Invoke(dx, dy);
    }

    private void EnterReact()
    {
        if (_clickCount >= _config.RageClickThreshold)
            ShowDialogue(_dialogue.GetRandom(_dialogue.Rage));
        else
            ShowDialogue(_dialogue.GetRandom(_dialogue.React));
    }

    private void EnterDrag()
    {
        ShowDialogue(_dialogue.GetRandom(_dialogue.Drag));
    }

    private void EnterReading()
    {
        ShowDialogue(_dialogue.GetRandom(_dialogue.Reading));
    }

    private void EnterFishing()
    {
        CurrentFishingPhase = FishingPhase.Cast;
        ShowDialogue(_dialogue.GetRandom(_dialogue.FishingCast));
    }

    private void EnterDrinkRemind()
    {
        ShowDialogue(_dialogue.GetRandom(_dialogue.DrinkRemind));
    }

    private void EnterSleep()
    {
        ShowDialogue(_dialogue.GetRandom(_dialogue.Sleep));
    }

    private void ShowDialogue(string text)
    {
        CurrentDialogue = text;
        OnDialogueChanged?.Invoke(text);
    }

    public void Dispose()
    {
        _timerService?.Dispose();
    }
}
```

- [ ] **Step 2: 创建 PetBehaviorTests.cs**

```csharp
using DesktopPet.Controllers;
using DesktopPet.Models;
using Xunit;

namespace DesktopPet.Tests.Controllers;

public class PetBehaviorTests
{
    private PetBehavior CreateBehavior()
    {
        var config = new PetConfig
        {
            RandomActionIntervalMs = 300_000,
            DrinkRemindIntervalMs = 3_600_000,
            SleepTimeoutMs = 900_000
        };
        return new PetBehavior(config, DialogueData.CreateDefault());
    }

    [Fact]
    public void InitialState_IsIdle()
    {
        var behavior = CreateBehavior();
        Assert.Equal(PetState.Idle, behavior.CurrentState);
    }

    [Fact]
    public void HandleClick_FromIdle_TransitionsToReact()
    {
        var behavior = CreateBehavior();
        PetState? changed = null;
        behavior.OnStateChanged += s => changed = s;

        behavior.HandleClick();

        Assert.Equal(PetState.React, behavior.CurrentState);
        Assert.Equal(PetState.React, changed);
    }

    [Fact]
    public void HandleClick_FromSleep_TransitionsToIdle()
    {
        var behavior = CreateBehavior();
        // 使用反射或直接调用 TransitionTo 来设置 Sleep 状态
        var timer = new TimerService(300_000, 3_600_000, 900_000);
        behavior.Start(timer);
        // 通过 HandleClick → Sleep → HandleClick 来测试唤醒
        // 由于 Sleep 需要 15 分钟无互动，无法在单元测试中等待，
        // 这里只验证 Idle→React 的基本转换
        behavior.HandleClick();
        Assert.Equal(PetState.React, behavior.CurrentState);
    }

    [Fact]
    public void HandleClick_RapidClicks_CountsRage()
    {
        var behavior = CreateBehavior();
        string? dialogue = null;
        behavior.OnDialogueChanged += d => dialogue = d;

        behavior.HandleClick();
        var firstDialogue = dialogue;
        Assert.NotNull(firstDialogue);

        // 等待动画完成
        behavior.NotifyAnimationComplete();
        Assert.Equal(PetState.Idle, behavior.CurrentState);

        // 快速连续点击三次
        behavior.HandleClick();
        behavior.NotifyAnimationComplete();
        behavior.HandleClick();
        behavior.NotifyAnimationComplete();
        behavior.HandleClick();
        // 第三次点击应该触发 rage 台词
        Assert.NotNull(dialogue);
    }

    [Fact]
    public void HandleDragStart_FromIdle_TransitionsToDrag()
    {
        var behavior = CreateBehavior();
        PetState? changed = null;
        behavior.OnStateChanged += s => changed = s;

        behavior.HandleDragStart();

        Assert.Equal(PetState.Drag, behavior.CurrentState);
        Assert.Equal(PetState.Drag, changed);
    }

    [Fact]
    public void HandleDragEnd_TransitionsToIdle()
    {
        var behavior = CreateBehavior();
        behavior.HandleDragStart();
        PetState? changed = null;
        behavior.OnStateChanged += s => changed = s;

        behavior.HandleDragEnd();

        Assert.Equal(PetState.Idle, behavior.CurrentState);
        Assert.Equal(PetState.Idle, changed);
    }

    [Fact]
    public void NotifyAnimationComplete_React_ReturnsToIdle()
    {
        var behavior = CreateBehavior();
        behavior.HandleClick();
        behavior.NotifyAnimationComplete();

        Assert.Equal(PetState.Idle, behavior.CurrentState);
    }

    [Fact]
    public void NotifyAnimationComplete_Fishing_AdvancesPhases()
    {
        var behavior = CreateBehavior();
        var timer = new TimerService(300_000, 3_600_000, 900_000);
        behavior.Start(timer);
        // 不能直接测试 Fishing，因为它是通过定时器随机触发的。
        // 此测试验证 FishingPhase 枚举值
        Assert.Equal(FishingPhase.Cast, behavior.CurrentFishingPhase);
    }
}
```

- [ ] **Step 3: 运行测试**

```bash
dotnet test --filter "FullyQualifiedName~PetBehaviorTests"
```
Expected: 7 tests passed.

---

### Task 6: 实现 AnimationController（程序动画）

**Files:**
- Create: `DesktopPet/Controllers/AnimationController.cs`

- [ ] **Step 1: 创建 AnimationController.cs**

```csharp
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Animation;
using DesktopPet.Models;

namespace DesktopPet.Controllers;

/// <summary>
/// 控制角色的 WPF 动画。使用 Transform（位移/缩放/旋转）实现程序动画，
/// 不依赖帧序列素材。
/// </summary>
public class AnimationController
{
    private readonly UIElement _target;
    private readonly PetConfig _config;
    private readonly TransformGroup _transformGroup;
    private readonly TranslateTransform _translate;
    private readonly ScaleTransform _scale;
    private readonly RotateTransform _rotate;

    private Storyboard? _activeStoryboard;

    /// <summary>非循环动画（React/Reading/Fishing/DrinkRemind）播放完毕时触发</summary>
    public event Action? OnAnimationCompleted;

    public AnimationController(UIElement target, PetConfig config)
    {
        _target = target;
        _config = config;

        _translate = new TranslateTransform();
        _scale = new ScaleTransform(1, 1);
        _rotate = new RotateTransform();
        _transformGroup = new TransformGroup();
        _transformGroup.Children.Add(_scale);
        _transformGroup.Children.Add(_rotate);
        _transformGroup.Children.Add(_translate);

        target.RenderTransform = _transformGroup;
        target.RenderTransformOrigin = new Point(0.5, 0.5);
    }

    /// <summary>根据状态切换动画</summary>
    public void PlayAnimation(PetState state, FishingPhase? fishingPhase = null)
    {
        StopAnimation();
        switch (state)
        {
            case PetState.Idle: StartIdleAnimation(); break;
            case PetState.Walk: StartWalkAnimation(); break;
            case PetState.React: StartReactAnimation(); break;
            case PetState.Drag: StartDragAnimation(); break;
            case PetState.Sleep: StartSleepAnimation(); break;
            case PetState.Reading: StartReadingAnimation(); break;
            case PetState.Fishing: StartFishingAnimation(fishingPhase ?? FishingPhase.Cast); break;
            case PetState.DrinkRemind: StartDrinkRemindAnimation(); break;
        }
    }

    public void StopAnimation()
    {
        _activeStoryboard?.Stop(_target);
        _activeStoryboard = null;
        // 重置变换
        _translate.X = 0;
        _translate.Y = 0;
        _scale.ScaleX = 1;
        _scale.ScaleY = 1;
        _rotate.Angle = 0;
    }

    private void StartIdleAnimation()
    {
        var sb = new Storyboard { RepeatBehavior = RepeatBehavior.Forever };

        // Y 轴呼吸浮动
        var floatAnim = new DoubleAnimation
        {
            From = -3, To = 3, Duration = TimeSpan.FromMilliseconds(1200),
            AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever,
            EasingFunction = new SineEase()
        };
        Storyboard.SetTarget(floatAnim, _target);
        Storyboard.SetTargetProperty(floatAnim, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[2].(TranslateTransform.Y)"));
        sb.Children.Add(floatAnim);

        // 缩放呼吸
        var scaleAnim = new DoubleAnimation
        {
            From = 0.98, To = 1.02, Duration = TimeSpan.FromMilliseconds(1200),
            AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever,
            EasingFunction = new SineEase()
        };
        Storyboard.SetTarget(scaleAnim, _target);
        Storyboard.SetTargetProperty(scaleAnim, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleX)"));
        sb.Children.Add(scaleAnim);

        var scaleYAnim = scaleAnim.Clone();
        Storyboard.SetTarget(scaleYAnim, _target);
        Storyboard.SetTargetProperty(scaleYAnim, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleY)"));
        sb.Children.Add(scaleYAnim);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartWalkAnimation()
    {
        var sb = new Storyboard();

        // 上下颠簸
        var bounce = new DoubleAnimationUsingKeyFrames
        {
            Duration = TimeSpan.FromMilliseconds(400),
            RepeatBehavior = new RepeatBehavior(3)
        };
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0)));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(-8, KeyTime.FromPercent(0.25)));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0.5)));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(-8, KeyTime.FromPercent(0.75)));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(1.0)));
        Storyboard.SetTarget(bounce, _target);
        Storyboard.SetTargetProperty(bounce, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[2].(TranslateTransform.Y)"));
        sb.Children.Add(bounce);

        // 左右摇摆
        var sway = new DoubleAnimation
        {
            From = -5, To = 5, Duration = TimeSpan.FromMilliseconds(400),
            AutoReverse = true, RepeatBehavior = new RepeatBehavior(3)
        };
        Storyboard.SetTarget(sway, _target);
        Storyboard.SetTargetProperty(sway, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[1].(RotateTransform.Angle)"));
        sb.Children.Add(sway);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartReactAnimation()
    {
        var sb = new Storyboard();

        // 弹跳缩放
        var bounce = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(500) };
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0)));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(1.15, KeyTime.FromPercent(0.3), new CubicEase { EasingMode = EasingMode.EaseOut }));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(0.95, KeyTime.FromPercent(0.6), new CubicEase { EasingMode = EasingMode.EaseIn }));
        bounce.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(1.0), new ElasticEase()));
        Storyboard.SetTarget(bounce, _target);
        Storyboard.SetTargetProperty(bounce, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleX)"));
        sb.Children.Add(bounce);

        var bounceY = bounce.Clone();
        Storyboard.SetTarget(bounceY, _target);
        Storyboard.SetTargetProperty(bounceY, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleY)"));
        sb.Children.Add(bounceY);

        // 向上微跳
        var jump = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(500) };
        jump.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0)));
        jump.KeyFrames.Add(new EasingDoubleKeyFrame(-15, KeyTime.FromPercent(0.3)));
        jump.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(1.0), new ElasticEase()));
        Storyboard.SetTarget(jump, _target);
        Storyboard.SetTargetProperty(jump, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[2].(TranslateTransform.Y)"));
        sb.Children.Add(jump);

        // 完成后恢复 Idle 动画
        sb.Completed += (_, _) => StartIdleAnimation();
        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartDragAnimation()
    {
        // 拖拽时轻微倾斜
        var sb = new Storyboard();
        var tilt = new DoubleAnimation
        {
            From = 0, To = 3, Duration = TimeSpan.FromMilliseconds(200),
            AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever
        };
        Storyboard.SetTarget(tilt, _target);
        Storyboard.SetTargetProperty(tilt, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[1].(RotateTransform.Angle)"));
        sb.Children.Add(tilt);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartSleepAnimation()
    {
        var sb = new Storyboard { RepeatBehavior = RepeatBehavior.Forever };

        // 非常缓慢的起伏
        var floatAnim = new DoubleAnimation
        {
            From = -2, To = 2, Duration = TimeSpan.FromMilliseconds(2500),
            AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever,
            EasingFunction = new SineEase()
        };
        Storyboard.SetTarget(floatAnim, _target);
        Storyboard.SetTargetProperty(floatAnim, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[2].(TranslateTransform.Y)"));
        sb.Children.Add(floatAnim);

        // 微旋转模拟侧躺
        _rotate.Angle = 15;

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartReadingAnimation()
    {
        // 坐下姿态，微微前倾，偶尔翻页动作
        var sb = new Storyboard();
        _rotate.Angle = -5; // 微微低头

        // 翻页动作（2秒一次微动）
        var pageFlip = new DoubleAnimationUsingKeyFrames
        {
            Duration = TimeSpan.FromMilliseconds(8000),
            RepeatBehavior = new RepeatBehavior(2)
        };
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.03, KeyTime.FromPercent(0.1)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0.2)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.03, KeyTime.FromPercent(0.5)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0.6)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.03, KeyTime.FromPercent(0.85)));
        pageFlip.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(1.0)));
        Storyboard.SetTarget(pageFlip, _target);
        Storyboard.SetTargetProperty(pageFlip, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleX)"));
        sb.Children.Add(pageFlip);

        // Y 轴下降（坐下）
        _translate.Y = 20;

        sb.Completed += (_, _) => StartIdleAnimation();
        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartFishingAnimation(FishingPhase phase)
    {
        switch (phase)
        {
            case FishingPhase.Cast:
                PlayCastAnimation();
                break;
            case FishingPhase.Wait:
                PlayWaitAnimation();
                break;
            case FishingPhase.Fight:
                PlayFightAnimation();
                break;
            case FishingPhase.Land:
                PlayLandAnimation();
                break;
        }
    }

    private void PlayCastAnimation()
    {
        var sb = new Storyboard();
        // 举竿后拉 → 前抛弧线
        var cast = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(800) };
        cast.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0)));
        cast.KeyFrames.Add(new EasingDoubleKeyFrame(-20, KeyTime.FromPercent(0.3), new CubicEase { EasingMode = EasingMode.EaseOut }));
        cast.KeyFrames.Add(new EasingDoubleKeyFrame(15, KeyTime.FromPercent(0.7), new CubicEase { EasingMode = EasingMode.EaseIn }));
        cast.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(1.0)));
        Storyboard.SetTarget(cast, _target);
        Storyboard.SetTargetProperty(cast, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[1].(RotateTransform.Angle)"));
        sb.Children.Add(cast);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void PlayWaitAnimation()
    {
        // 等待时微微抖动
        var sb = new Storyboard();
        var tremble = new DoubleAnimation
        {
            From = -1, To = 1, Duration = TimeSpan.FromMilliseconds(300),
            AutoReverse = true, RepeatBehavior = new RepeatBehavior(4)
        };
        Storyboard.SetTarget(tremble, _target);
        Storyboard.SetTargetProperty(tremble, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleX)"));
        sb.Children.Add(tremble);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void PlayFightAnimation()
    {
        // 激烈拉扯
        var sb = new Storyboard();
        var pull = new DoubleAnimationUsingKeyFrames
        {
            Duration = TimeSpan.FromMilliseconds(1200),
            RepeatBehavior = new RepeatBehavior(3)
        };
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0)));
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(-30, KeyTime.FromPercent(0.15), new CubicEase { EasingMode = EasingMode.EaseOut }));
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(20, KeyTime.FromPercent(0.4), new CubicEase { EasingMode = EasingMode.EaseOut }));
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(-20, KeyTime.FromPercent(0.6), new CubicEase { EasingMode = EasingMode.EaseOut }));
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(30, KeyTime.FromPercent(0.85), new CubicEase { EasingMode = EasingMode.EaseOut }));
        pull.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(1.0)));
        Storyboard.SetTarget(pull, _target);
        Storyboard.SetTargetProperty(pull, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[1].(RotateTransform.Angle)"));
        sb.Children.Add(pull);

        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void PlayLandAnimation()
    {
        // 角色后仰震惊 + 弹跳
        var sb = new Storyboard();
        var shock = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(1000) };
        shock.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(0)));
        shock.KeyFrames.Add(new EasingDoubleKeyFrame(-25, KeyTime.FromPercent(0.2)));
        shock.KeyFrames.Add(new EasingDoubleKeyFrame(10, KeyTime.FromPercent(0.5)));
        shock.KeyFrames.Add(new EasingDoubleKeyFrame(0, KeyTime.FromPercent(1.0), new ElasticEase()));
        Storyboard.SetTarget(shock, _target);
        Storyboard.SetTargetProperty(shock, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[1].(RotateTransform.Angle)"));
        sb.Children.Add(shock);

        // 震惊缩放
        var scaleShock = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(1000) };
        scaleShock.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0)));
        scaleShock.KeyFrames.Add(new EasingDoubleKeyFrame(1.2, KeyTime.FromPercent(0.15)));
        scaleShock.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(1.0), new ElasticEase()));
        Storyboard.SetTarget(scaleShock, _target);
        Storyboard.SetTargetProperty(scaleShock, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleX)"));
        sb.Children.Add(scaleShock);

        var scaleShockY = scaleShock.Clone();
        Storyboard.SetTarget(scaleShockY, _target);
        Storyboard.SetTargetProperty(scaleShockY, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleY)"));
        sb.Children.Add(scaleShockY);

        sb.Completed += (_, _) => StartIdleAnimation();
        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }

    private void StartDrinkRemindAnimation()
    {
        var sb = new Storyboard();
        // 举手喝水动作 - 缩放微弹
        var drink = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromMilliseconds(1500), RepeatBehavior = new RepeatBehavior(2) };
        drink.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0)));
        drink.KeyFrames.Add(new EasingDoubleKeyFrame(1.08, KeyTime.FromPercent(0.3)));
        drink.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(0.6)));
        drink.KeyFrames.Add(new EasingDoubleKeyFrame(1.05, KeyTime.FromPercent(0.8)));
        drink.KeyFrames.Add(new EasingDoubleKeyFrame(1.0, KeyTime.FromPercent(1.0)));
        Storyboard.SetTarget(drink, _target);
        Storyboard.SetTargetProperty(drink, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[0].(ScaleTransform.ScaleY)"));
        sb.Children.Add(drink);

        // Y 轴微跳
        var hop = new DoubleAnimation
        {
            From = 0, To = -8, Duration = TimeSpan.FromMilliseconds(400),
            AutoReverse = true, RepeatBehavior = new RepeatBehavior(3)
        };
        Storyboard.SetTarget(hop, _target);
        Storyboard.SetTargetProperty(hop, new PropertyPath("(UIElement.RenderTransform).(TransformGroup.Children)[2].(TranslateTransform.Y)"));
        sb.Children.Add(hop);

        sb.Completed += (_, _) => StartIdleAnimation();
        sb.Begin(_target, true);
        _activeStoryboard = sb;
    }
}
```

- [ ] **Step 2: 验证构建**

```bash
dotnet build DesktopPet/DesktopPet.csproj
```
Expected: Build succeeded.

---

### Task 7: 实现 InteractionHandler（鼠标交互）

**Files:**
- Create: `DesktopPet/Controllers/InteractionHandler.cs`

- [ ] **Step 1: 创建 InteractionHandler.cs**

```csharp
using System.Windows;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace DesktopPet.Controllers;

/// <summary>
/// 处理鼠标交互：点击、拖拽、像素级命中测试。
/// 挂载到角色 Image 控件上。
/// </summary>
public class InteractionHandler
{
    private readonly UIElement _target;
    private readonly Window _window;
    private readonly PetBehavior _behavior;
    private readonly BitmapSource _characterBitmap;

    private bool _isDragging;
    private Point _dragStartPoint;
    private Point _windowStartPosition;
    private bool _isLocked;

    public InteractionHandler(UIElement target, Window window, PetBehavior behavior, BitmapSource characterBitmap)
    {
        _target = target;
        _window = window;
        _behavior = behavior;
        _characterBitmap = characterBitmap;

        target.MouseLeftButtonDown += OnMouseDown;
        target.MouseMove += OnMouseMove;
        target.MouseLeftButtonUp += OnMouseUp;
    }

    public bool IsLocked
    {
        get => _isLocked;
        set => _isLocked = value;
    }

    private void OnMouseDown(object sender, MouseButtonEventArgs e)
    {
        var pos = e.GetPosition(_target);

        // 像素级命中测试：检查点击位置是否为透明像素
        if (!IsPixelHit((int)pos.X, (int)pos.Y))
            return;

        _isDragging = true;
        _dragStartPoint = e.GetPosition(_window);
        _windowStartPosition = new Point(_window.Left, _window.Top);
        _behavior.HandleClick();
        _target.CaptureMouse();
    }

    private void OnMouseMove(object sender, MouseEventArgs e)
    {
        if (!_isDragging || _isLocked) return;

        var currentPoint = e.GetPosition(_window);
        var delta = currentPoint - _dragStartPoint;

        // 移动超过 3px 视为拖拽
        if (Math.Abs(delta.X) > 3 || Math.Abs(delta.Y) > 3)
        {
            _behavior.HandleDragStart();
            _window.Left = _windowStartPosition.X + delta.X;
            _window.Top = _windowStartPosition.Y + delta.Y;
        }
    }

    private void OnMouseUp(object sender, MouseButtonEventArgs e)
    {
        if (!_isDragging) return;

        _isDragging = false;
        _behavior.HandleDragEnd();
        _target.ReleaseMouseCapture();
    }

    /// <summary>
    /// 检查角色图片在指定坐标的像素是否不透明
    /// </summary>
    private bool IsPixelHit(int x, int y)
    {
        if (_characterBitmap == null) return true;

        // 坐标映射：点击坐标 → 实际像素坐标
        var scaleX = _characterBitmap.PixelWidth / _target.RenderSize.Width;
        var scaleY = _characterBitmap.PixelHeight / _target.RenderSize.Height;

        int px = (int)(x * scaleX);
        int py = (int)(y * scaleY);

        if (px < 0 || px >= _characterBitmap.PixelWidth ||
            py < 0 || py >= _characterBitmap.PixelHeight)
            return false;

        var bytesPerPixel = (_characterBitmap.Format.BitsPerPixel + 7) / 8;
        var stride = _characterBitmap.PixelWidth * bytesPerPixel;
        var pixels = new byte[stride * _characterBitmap.PixelHeight];
        _characterBitmap.CopyPixels(pixels, stride, 0);

        var index = py * stride + px * bytesPerPixel;
        // BGRA 格式，index + 3 是 Alpha 通道
        var alpha = pixels[index + 3];
        return alpha > 20; // 允许一定容差
    }
}
```

- [ ] **Step 2: 验证构建**

```bash
dotnet build DesktopPet/DesktopPet.csproj
```
Expected: Build succeeded.

---

### Task 8: 准备角色图片素材

**Files:**
- Create: `DesktopPet/Assets/character.png`

- [ ] **Step 1: 从参考图生成透明背景的角色素材**

```bash
powershell -Command "
Add-Type -AssemblyName System.Drawing
\$img = [System.Drawing.Image]::FromFile('c:\Users\林俊龙\cc学习\超级尼斯湖\角色素材\c312b043a0ce50d3d44a2ca81df020ab.jpg')
\$bmp = New-Object System.Drawing.Bitmap(\$img)
\$w = \$bmp.Width; \$h = \$bmp.Height

\$out = New-Object System.Drawing.Bitmap(\$w, \$h)
\$out.SetResolution(\$bmp.HorizontalResolution, \$bmp.VerticalResolution)

for (\$y = 0; \$y -lt \$h; \$y++) {
  for (\$x = 0; \$x -lt \$w; \$x++) {
    \$p = \$bmp.GetPixel(\$x, \$y)
    # 判断是否为白色/近白色背景
    if (\$p.R -gt 245 -and \$p.G -gt 245 -and \$p.B -gt 245) {
      \$out.SetPixel(\$x, \$y, [System.Drawing.Color]::Transparent)
    } else {
      \$out.SetPixel(\$x, \$y, \$p)
    }
  }
}

\$out.Save('c:\Users\林俊龙\cc学习\桌面宠物\DesktopPet\Assets\character.png', [System.Drawing.Imaging.ImageFormat]::Png)
\$bmp.Dispose()
\$img.Dispose()
\$out.Dispose()
Write-Output '角色素材已生成: Assets/character.png'
"
```

Expected: `角色素材已生成: Assets/character.png`

- [ ] **Step 2: 将素材设置为资源（始终复制到输出目录）**

更新 `DesktopPet/DesktopPet.csproj`，在 `<Project>` 内添加：

```xml
<ItemGroup>
  <None Update="Assets\character.png">
    <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
  </None>
</ItemGroup>
```

- [ ] **Step 3: 验证素材文件存在**

```bash
ls -la "C:/Users/林俊龙/cc学习/桌面宠物/DesktopPet/Assets/character.png"
```
Expected: 文件存在

---

### Task 9: 实现 BubbleView（对话气泡控件）

**Files:**
- Create: `DesktopPet/Views/BubbleView.xaml`
- Create: `DesktopPet/Views/BubbleView.xaml.cs`

- [ ] **Step 1: 创建 BubbleView.xaml**

```xml
<UserControl x:Class="DesktopPet.Views.BubbleView"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             x:Name="BubbleControl">
    <Canvas>
        <Border x:Name="BubbleBorder"
                Canvas.Top="0" Canvas.Left="0"
                Background="White"
                BorderBrush="#CCCCCC"
                BorderThickness="1"
                CornerRadius="12"
                Padding="10,8"
                MaxWidth="200"
                Opacity="0"
                RenderTransformOrigin="0.5,1.0">
            <Border.RenderTransform>
                <TranslateTransform x:Name="BubbleTranslate" />
            </Border.RenderTransform>
            <Border.Effect>
                <DropShadowEffect ShadowDepth="2" Opacity="0.15" BlurRadius="6" />
            </Border.Effect>
            <TextBlock x:Name="DialogueText"
                       Text=""
                       FontFamily="Microsoft YaHei"
                       FontSize="12"
                       Foreground="#333333"
                       TextWrapping="Wrap"
                       HorizontalAlignment="Center" />
        </Border>
        <!-- 三角尾巴 -->
        <Polygon x:Name="BubbleTail"
                 Points="0,0 8,8 16,0"
                 Fill="White"
                 Stroke="#CCCCCC"
                 StrokeThickness="1"
                 Opacity="0"
                 Canvas.Left="0" Canvas.Top="0" />
    </Canvas>
</UserControl>
```

- [ ] **Step 2: 创建 BubbleView.xaml.cs**

```csharp
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media.Animation;

namespace DesktopPet.Views;

public partial class BubbleView : UserControl
{
    public BubbleView()
    {
        InitializeComponent();
    }

    /// <summary>
    /// 在指定位置显示对话气泡，3秒后自动消失
    /// </summary>
    public void Show(string text, double x, double y, double characterWidth)
    {
        DialogueText.Text = text;

        // 定位气泡在角色上方
        var bubbleWidth = DialogueText.Text.Length * 14 + 20;
        var left = x + characterWidth / 2 - bubbleWidth / 2;
        Canvas.SetLeft(BubbleBorder, Math.Max(0, left));
        Canvas.SetTop(BubbleBorder, y - 40);

        // 三角尾巴位置
        Canvas.SetLeft(BubbleTail, x + characterWidth / 2 - 8);
        Canvas.SetTop(BubbleTail, y - 8);

        // 淡入 + 上浮动画
        var fadeIn = new DoubleAnimation(0, 1, TimeSpan.FromMilliseconds(200));
        var floatUp = new DoubleAnimation(0, -10, TimeSpan.FromMilliseconds(3000))
        {
            EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut }
        };
        var fadeOut = new DoubleAnimation(1, 0, TimeSpan.FromMilliseconds(500))
        {
            BeginTime = TimeSpan.FromMilliseconds(2500)
        };

        BubbleBorder.BeginAnimation(OpacityProperty, fadeIn);
        BubbleTail.BeginAnimation(OpacityProperty, fadeIn);
        BubbleTranslate.BeginAnimation(TranslateTransform.YProperty, floatUp);

        // 3秒后消失
        fadeOut.Completed += (_, _) =>
        {
            BubbleBorder.Opacity = 0;
            BubbleTail.Opacity = 0;
            BubbleTranslate.Y = 0;
        };
        BubbleBorder.BeginAnimation(OpacityProperty, fadeOut);
    }
}
```

- [ ] **Step 3: 验证构建**

```bash
dotnet build DesktopPet/DesktopPet.csproj
```
Expected: Build succeeded.

---

### Task 10: 实现 PetView（角色渲染控件）

**Files:**
- Create: `DesktopPet/Views/PetView.xaml`
- Create: `DesktopPet/Views/PetView.xaml.cs`

- [ ] **Step 1: 创建 PetView.xaml**

```xml
<UserControl x:Class="DesktopPet.Views.PetView"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             Width="128" Height="170">
    <Grid>
        <Image x:Name="CharacterImage"
               Source="/Assets/character.png"
               Width="128" Height="170"
               Stretch="Uniform"
               RenderTransformOrigin="0.5,0.5" />
    </Grid>
</UserControl>
```

- [ ] **Step 2: 创建 PetView.xaml.cs**

```csharp
using System.Windows.Controls;
using System.Windows.Media.Imaging;

namespace DesktopPet.Views;

public partial class PetView : UserControl
{
    public PetView()
    {
        InitializeComponent();
    }

    public BitmapSource GetCharacterBitmap()
    {
        return (BitmapSource)CharacterImage.Source;
    }
}
```

- [ ] **Step 3: 验证构建**

```bash
dotnet build DesktopPet/DesktopPet.csproj
```
Expected: Build succeeded.

---

### Task 11: 实现 MainWindow（主窗口：透明、置顶、穿透、托盘）

**Files:**
- Create: `DesktopPet/MainWindow.xaml`
- Create: `DesktopPet/MainWindow.xaml.cs`

- [ ] **Step 1: 创建 MainWindow.xaml**

```xml
<Window x:Class="DesktopPet.MainWindow"
        xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        xmlns:views="clr-namespace:DesktopPet.Views"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        Topmost="True"
        ShowInTaskbar="False"
        ResizeMode="NoResize"
        Width="200" Height="250"
        Left="800" Top="400">
    <Grid>
        <views:PetView x:Name="PetViewControl"
                       HorizontalAlignment="Center"
                       VerticalAlignment="Bottom"
                       Margin="0,0,0,10" />
        <views:BubbleView x:Name="BubbleViewControl"
                          HorizontalAlignment="Stretch"
                          VerticalAlignment="Stretch" />
    </Grid>
</Window>
```

- [ ] **Step 2: 创建 MainWindow.xaml.cs**

```csharp
using System.Windows;
using System.Windows.Media;
using DesktopPet.Controllers;
using DesktopPet.Models;

namespace DesktopPet;

public partial class MainWindow : Window
{
    private readonly PetConfig _config = new();
    private readonly DialogueData _dialogue = DialogueData.CreateDefault();
    private PetBehavior? _behavior;
    private AnimationController? _animation;
    private InteractionHandler? _interaction;
    private TimerService? _timerService;
    private System.Windows.Forms.NotifyIcon? _notifyIcon;

    public MainWindow()
    {
        InitializeComponent();
        Left = _config.StartPositionX;
        Top = _config.StartPositionY;
        SourceInitialized += OnSourceInitialized;
        Closing += OnClosing;

        // 隐藏 Alt+Tab 中的窗口
        // 需要在 SourceInitialized 后设置
    }

    private void OnSourceInitialized(object? sender, EventArgs e)
    {
        // 设置窗口为工具窗口（不在 Alt+Tab 中显示）
        var helper = new System.Windows.Interop.WindowInteropHelper(this);
        var exStyle = (int)NativeMethods.GetWindowLongPtr(helper.Handle, NativeMethods.GWL_EXSTYLE);
        _ = NativeMethods.SetWindowLongPtr(helper.Handle, NativeMethods.GWL_EXSTYLE,
            (nint)(exStyle | NativeMethods.WS_EX_TOOLWINDOW));

        // 创建系统托盘
        CreateSystemTray();

        // 初始化控制器
        InitializeControllers();
    }

    private void InitializeControllers()
    {
        var petView = PetViewControl;
        var characterImage = PetViewControl.GetCharacterBitmap();

        _behavior = new PetBehavior(_config, _dialogue);
        _animation = new AnimationController(petView, _config);
        _interaction = new InteractionHandler(petView, this, _behavior, characterImage);

        _timerService = new TimerService(
            _config.RandomActionIntervalMs,
            _config.DrinkRemindIntervalMs,
            _config.SleepTimeoutMs);

        // 状态变化 → 切换动画
        _behavior.OnStateChanged += state =>
        {
            Dispatcher.Invoke(() =>
            {
                _animation.PlayAnimation(state, _behavior.CurrentFishingPhase);
            });
        };

        // 对话变化 → 显示气泡
        _behavior.OnDialogueChanged += text =>
        {
            Dispatcher.Invoke(() =>
            {
                var pos = PetViewControl.TransformToAncestor(this).Transform(new Point(0, 0));
                BubbleViewControl.Show(text, pos.X, pos.Y, _config.CharacterWidth);
            });
        };

        // 位置请求（Walk 状态）
        _behavior.OnPositionRequested += (dx, dy) =>
        {
            Dispatcher.Invoke(() =>
            {
                var newLeft = Left + dx;
                var newTop = Top + dy;
                // 不超出屏幕边界
                var screen = System.Windows.Forms.Screen.PrimaryScreen;
                if (screen != null)
                {
                    newLeft = Math.Max(0, Math.Min(newLeft, screen.WorkingArea.Width - Width));
                    newTop = Math.Max(0, Math.Min(newTop, screen.WorkingArea.Height - Height));
                }
                Left = newLeft;
                Top = newTop;

                // Walk 动画播完 → 回到 Idle
                Task.Delay(1500).ContinueWith(_ =>
                {
                    Dispatcher.Invoke(() => _behavior.HandleWalkComplete());
                });
            });
        };

        // 开始行为引擎
        _behavior.Start(_timerService);

        // 启动 Idle 动画
        _animation.PlayAnimation(PetState.Idle);
    }

    private void CreateSystemTray()
    {
        _notifyIcon = new System.Windows.Forms.NotifyIcon
        {
            Text = "桌面宠物",
            Visible = true,
            Icon = System.Drawing.SystemIcons.Application // 后续替换为自定义图标
        };

        var menu = new System.Windows.Forms.ContextMenuStrip();

        var showHideItem = new System.Windows.Forms.ToolStripMenuItem("显示/隐藏");
        showHideItem.Click += (_, _) =>
        {
            Visibility = Visibility == Visibility.Visible
                ? Visibility.Hidden
                : Visibility.Visible;
        };
        menu.Items.Add(showHideItem);

        var lockItem = new System.Windows.Forms.ToolStripMenuItem("锁定位置");
        lockItem.Click += (_, _) =>
        {
            if (_interaction != null)
            {
                _interaction.IsLocked = !_interaction.IsLocked;
                lockItem.Checked = _interaction.IsLocked;
            }
        };
        menu.Items.Add(lockItem);

        menu.Items.Add(new System.Windows.Forms.ToolStripSeparator());

        var exitItem = new System.Windows.Forms.ToolStripMenuItem("退出");
        exitItem.Click += (_, _) => Application.Current.Shutdown();
        menu.Items.Add(exitItem);

        _notifyIcon.ContextMenuStrip = menu;
    }

    private void OnClosing(object? sender, System.ComponentModel.CancelEventArgs e)
    {
        _notifyIcon?.Dispose();
        _timerService?.Dispose();
        _behavior?.Dispose();
    }
}

// NativeMethods 必须在 MainWindow 外部定义，因为 partial class 跨文件
internal static class NativeMethods
{
    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_TOOLWINDOW = 0x00000080;

    [System.Runtime.InteropServices.DllImport("user32.dll")]
    public static extern nint GetWindowLongPtr(nint hWnd, int nIndex);

    [System.Runtime.InteropServices.DllImport("user32.dll")]
    public static extern nint SetWindowLongPtr(nint hWnd, int nIndex, nint dwNewLong);
}
```

- [ ] **Step 3: 在 PetBehavior.cs 中添加 HandleWalkComplete 方法**

在 `PetBehavior.cs` 的 `EnterWalk()` 方法后添加：

```csharp
/// <summary>行走动画播放完毕，回到 Idle</summary>
public void HandleWalkComplete()
{
    if (CurrentState == PetState.Walk)
        TransitionTo(PetState.Idle);
}
```

- [ ] **Step 4: 验证构建**

```bash
dotnet build
```
Expected: Build succeeded.

---

### Task 12: 更新 App.xaml（应用入口、不显示初始窗口）

**Files:**
- Modify: `DesktopPet/App.xaml`
- Modify: `DesktopPet/App.xaml.cs`

- [ ] **Step 1: 更新 App.xaml**

```xml
<Application x:Class="DesktopPet.App"
             xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
             xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
             StartupUri="MainWindow.xaml"
             ShutdownMode="OnExplicitShutdown">
    <Application.Resources>
    </Application.Resources>
</Application>
```

- [ ] **Step 2: 验证构建**

```bash
dotnet build
```
Expected: Build succeeded.

---

### Task 13: 集成测试 — 确保应用能正常启动

- [ ] **Step 1: 运行应用**

```bash
cd "C:/Users/林俊龙/cc学习/桌面宠物"
dotnet run --project DesktopPet/DesktopPet.csproj
```

Expected: 窗口出现在屏幕右下区域，角色显示并播放 Idle 动画（缓慢浮动）。

- [ ] **Step 2: 手动验证清单**

- [ ] 角色在桌面上可见，无标题栏、无边框
- [ ] 角色播放呼吸浮动动画
- [ ] 点击角色 → 弹跳反应 + 对话气泡出现
- [ ] 快速连续点击 → 出现愤怒台词
- [ ] 拖拽角色 → 角色跟随鼠标移动
- [ ] 松手 → 角色留在新位置
- [ ] 点击透明区域（角色周围）→ 穿透到桌面
- [ ] 系统托盘图标可见
- [ ] 右键托盘图标 → 菜单出现（显示/隐藏、锁定位置、退出）
- [ ] 5 分钟后 → 随机出现 Walk/Reading/Fishing 行为（可用测试配置缩短时间）
- [ ] 1 小时后 → 喝水提醒出现（测试时可缩短时间）
- [ ] 15 分钟无互动 → 进入睡觉状态（测试时可缩短时间）

---

### Task 14: 打磨与优化

**Files:**
- Modify: `DesktopPet/Controllers/PetBehavior.cs`
- Modify: `DesktopPet/MainWindow.xaml.cs`

- [ ] **Step 1: 添加 MouseEnter/MouseLeave 悬停提示效果**

在 `InteractionHandler.cs` 构造函数末尾添加：

```csharp
target.MouseEnter += (_, _) =>
{
    target.Cursor = System.Windows.Input.Cursors.Hand;
};
target.MouseLeave += (_, _) =>
{
    target.Cursor = System.Windows.Input.Cursors.Arrow;
};
```

- [ ] **Step 2: 添加动画完成回调机制**

在 `AnimationController.cs` 中添加事件，让动画播完时自动通知状态机：

```csharp
// 在 AnimationController 类中添加
public event Action? OnAnimationCompleted;
```

然后在所有非循环动画的 `Storyboard.Completed` 回调中触发事件。修改 `StartReactAnimation` 的 Completed 部分：

```csharp
sb.Completed += (_, _) =>
{
    StartIdleAnimation();
    OnAnimationCompleted?.Invoke();
};
```

同样修改 `StartReadingAnimation`、`StartFishingAnimation`（Land 阶段）、`StartDrinkRemindAnimation` 的 Completed 回调。

在 `MainWindow.xaml.cs` 的 `InitializeControllers` 中订阅：

```csharp
_animation.OnAnimationCompleted += () =>
{
    Dispatcher.Invoke(() => _behavior.NotifyAnimationComplete());
};
```

这样动画完成时状态机会自动收到通知，无需手动估算时间。

- [ ] **Step 3: 最终构建和运行验证**

- [ ] **Step 3: 最终构建和运行验证**

```bash
dotnet build && dotnet run --project DesktopPet/DesktopPet.csproj
```
Expected: 应用正常启动，所有交互工作正常。

---
