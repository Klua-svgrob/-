# FLOAT API 1.5.0

`ui.lua` 和 `visuals.lua` 都直接返回库，不依赖文件系统、别的 UI 库或模块加载器。可用 GitHub Raw + loadstring 加载；Studio 中可放进 ModuleScript 后 require。普通 LocalScript 没有执行器的 loadstring / HttpGet 权限，使用 ModuleScript 接入。

仓库为 https://github.com/Klua-svgrob/- ，上传到 main 分支根目录后可分别使用：

```lua
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/-/main/ui.lua"))()
-- 可选；只需要 UI 时省略这一行。
local Visuals = loadstring(game:HttpGet("https://raw.githubusercontent.com/Klua-svgrob/-/main/visuals.lua"))()
```

## UI 库

```lua
local ui = UI:Create({
    Title = "My client",
    Columns = 6,       -- 1–8，窄屏自动减少
    Gap = 14,          -- 8–36 像素
    Theme = "水影蓝",  -- 水影蓝 / 紫罗兰 / 石墨 / 雾白
    ToggleKey = Enum.KeyCode.RightShift,
    ExclusiveKeys = true, -- 默认：优先处理菜单键与已绑定功能键
})
local category = ui:CreatePanel({Id = "render", Title = "Render"})
local feature = category:AddModule({
    Id = "my-feature", -- 同一 UI 内唯一，用于查询和状态集成
    Text = "MyFeature",
    Description = "鼠标悬停时显示的说明",
    Default = false,
    Callback = function(enabled) end,
})
ui:Finish() -- 初始化结束，进行第一次完整排布
```

`Id` 可以省略，此时会生成本次会话的 ID。需要稳定引用时显式提供。

默认 `RightShift` 控制显示/隐藏；隐藏后不创建恢复按钮或其他可见 UI 控件，再按同一个快捷键即可恢复。可通过 ToggleKey 覆盖默认键。输入文本时不响应快捷键；Destroy 是完全卸载，需要重跑脚本。

| 接口 | 作用 |
|---|---|
| `ui:CreatePanel(options)` | 创建分类悬浮窗 |
| `category:AddModule(options)` | 创建可开关模块行 |
| `module:Set(bool, silent?)` | 更新开关；silent 跳过业务 Callback，但仍发送状态事件 |
| `module:SetExpanded(bool)` | 展开 / 收起该模块的设置 |
| `category:SetCollapsed(bool)` | 折叠分类窗 |
| `category:SetVisible(bool)` | 隐藏 / 显示分类窗 |
| `ui:GetModule(id)` | 返回模块控制对象，未知 ID 返回 nil |
| `ui:GetModules()` | 返回模块快照数组，每项为 `{Id, Name, Enabled, Category}` |
| `ui:GetTheme()` | 返回主题名称和颜色表副本 |
| `ui:SetTheme(name)` | 修改主题并通知扩展 |
| `ui:SetTransparency(0.12)` | 分类窗背景透明度，0–0.6 |
| `ui:SetColumns(6)` / `ui:SetGap(14)` | 修改排布并整理窗口 |
| `ui:Reflow(true)` | 恢复自动排布并回到滚动顶部 |
| `ui:RestoreAll()` / `ui:ExpandAll()` | 找回隐藏分类 / 展开分类 |
| `ui:SetVisible(bool)` | 显示 / 隐藏 ClickGUI，不影响独立视觉 HUD |
| `ui:SetToggleKey(Enum.KeyCode / name)` | 改变菜单键并立即刷新优先输入映射 |
| `ui:SetExclusiveKeys(bool)` | 启用 / 停用本地高优先级输入处理 |
| `ui:GetInputRoutingState()` | 返回 Enabled / Bound / Priority / Error 状态 |
| `ui:IsInputReserved(inputObject)` | 接入脚本可在自己的原始输入监听里检查是否应让 UI 优先处理 |
| `ui:Destroy()` | 清理输入、UI 和附着扩展 |
| `ui:On(event, callback)` | 订阅生命周期或状态事件 |
| `connection:Disconnect()` | 取消订阅 |
| `ui:CreateLayer(name, displayOrder?)` | 创建和 UI 同一挂载位置的独立 ScreenGui |
| `ui:RemoveLayer(layer)` | 删除通过 CreateLayer 创建的图层 |
| `ui:Dispatch(callback, ...)` | 从库加载时捕获的协程上下文调度扩展代码 |

事件回调同步执行，宜轻量且不 yield。要创建实例或执行复杂代码时使用 `ui:Dispatch`，不要在 On 事件里阻塞布局和输入。

| event | callback 参数 |
|---|---|
| `ModuleChanged` | module, enabled |
| `ModuleRegistered` | module |
| `ThemeChanged` | name, paletteCopy |
| `VisibilityChanged` | visible |
| `Destroying` | 无；只触发一次，此时 UI.Alive 已为 false |

```lua
local observer = ui:On("ModuleChanged", function(module, enabled)
    print(module.Id, enabled)
end)
observer:Disconnect()
```

## 控件

下面方法同时适用于 category 与 module；放在 module 内的控件会随右键展开。

```lua
local toggle = feature:AddToggle({Text="Enabled", Default=false,
    Callback=function(value) end})
local slider = feature:AddSlider({Text="Amount", Min=0, Max=100,
    Step=1, Default=50, Format="%d", Callback=function(value) end})
local select = feature:AddDropdown({Text="Mode", Values={"A","B"},
    Default="A", Callback=function(value) end})
local input = feature:AddTextBox({Text="Name", Default="", Multiline=false,
    Placeholder="Type here", Callback=function(value) end})
local button = feature:AddButton({Text="Run", Callback=function() end})
local label = feature:AddLabel({Text="Description", Size=12, Bold=false})
feature:AddSection("Section title")

toggle:Set(true)        -- 触发业务回调
slider:Set(25, true)    -- 静默更新，不触发业务回调
input:Set("New text")
button:SetText("Done")
label:Set("Updated")
```

初始值不调用 Callback。输入框在失去焦点时提交修改。业务 Callback 经保护调度，报错输出到 warn，不会让 UI 整体停止。UI 卸载后的未开始回调不再执行；接入者启动的长期任务仍应自行清理。

### 模块快捷键

每个普通模块自动在右键设置中添加 Bind 行。创建模块时传 `Keybind=false` 可以省略；传 `Keybind="K"` 可以指定初始键。菜单键默认 RightShift，不能绑定为普通模块键。

```lua
feature:SetKeybind("K", "Toggle")
feature.Keybind:BeginCapture()
feature.Keybind:Set("MouseButton2")
feature.Keybind:SetMode("Hold")
print(feature.Keybind:GetValue(), feature.Keybind:GetMode(), feature.Keybind:GetState())
feature.Keybind:Set("None")
```

Toggle 每次物理按下切换一次，忽略重复按下事件。Hold 按住期间启用，松开、失焦、重新绑定时恢复按下前的模块状态。Always 不依赖按键，设定时启用模块。Esc 取消录入，Backspace / Delete 清空绑定。录入期间不触发菜单或已绑定模块。隐藏菜单仍可使用模块热键；文本输入时不触发。

分类或模块也可直接 `:AddKeybind({Text="Action", Default="LeftAlt", Mode="Hold", OnState=function(active) end, Callback=function(key,mode) end})` 创建独立绑定。OnState 处理按键状态，Callback 只处理键位/模式变更；`Target=module` 可驱动某个模块。`Passive=true` 只负责录入与显示，不接管触发行为。

### 本地高优先级输入

默认 `ExclusiveKeys=true`。库用 ContextActionService:BindActionAtPriority 注册优先级 10000 的动作，只接收菜单键、非 Passive / 非 Always 且有实际键位的绑定。返回 Sink 阻止较低优先级动作继续处理；不修改服务器事件或游戏的输入连接。

```lua
ui:SetExclusiveKeys(true)
print(ui:GetInputRoutingState().Bound) -- 真实注册结果，失败原因在 Error
module.Keybind:SetConsume(false)       -- 该绑定恢复普通输入方式
module.Keybind:SetConsume(true)
ui:SetToggleKey("Insert")              -- 不直接赋值 ui.ToggleKey，以便即时更新映射

-- 你自己的额外输入监听可以主动让出 UI 已保留的键：
UserInputService.InputBegan:Connect(function(input, processed)
    if ui:IsInputReserved(input) then return end
    -- other client actions
end)
```

独立 AddKeybind 还可传 `Consume=false` 初始化为普通输入。未绑定的键继续 Pass，输入框打字时放行。菜单显示时暂停鼠标功能键，避免点击设置时同时启用模块；录入新键期间仍可选择鼠标按键。隐藏菜单后鼠标功能键恢复。

CAS 与 UserInputService 使用同一份输入去重状态，处理回调先后顺序、Hold End / Cancel、录入新键和菜单改绑。卸载会 UnbindAction；服务不可用或注册失败时 Bound=false，并保留普通 UI 输入路径。

这个机制仅覆盖本地动作优先级。其他脚本的原始 UserInputService 监听、IsKeyDown 轮询和独立远程调用不受 Sink 全局屏蔽；服务端不会直接从本库接收键位，但仍可能从游戏原有逻辑收到相应消息。接口不保证全局独占或阻断服务器通信。

### 颜色和动态选项

`panel:AddColorPicker({Text="Color", Default=Color3.fromRGB(80,140,230), Callback=function(color) end})` 创建色块和 HEX 输入，支持 `:Set(Color3, silent)`。输入六位 HEX（可带 #）并失焦提交，格式错误时恢复原值。模块内也支持相同接口。

下拉框控制对象新增 `:SetValues(values, silent)`，用于皮肤/武器等动态目录。旧值仍在新列表时保留，否则选择首项。删除动态行时会同时回收其布局空间。

## 单独选择视觉模块

只加载 `ui.lua` 不包含任何视觉扩展，也不会隐式下载它。`visuals.lua` 加载时只返回库；调用 Attach 后默认所有功能关闭，不创建 HUD、修改 Lighting / FOV 或注册帧更新。

```lua
local visuals = Visuals:Attach(ui) -- 没有副作用的默认接入
local controls = visuals:CreateControls(renderCategory) -- 可选，生成十五个关闭的开关

visuals:SetEnabled("Watermark", true)
visuals:Configure("Watermark", {Label="My client"})
visuals:SetEnabled("ArrayList", true)
```

也可以不创建 CreateControls，完全由自己的 UI / 配置调用接口：

```lua
local visuals = Visuals:Attach(ui, {
    MaxEntities=48, -- 最多追踪 1–128 个其他玩家，默认 48
    Enabled={Watermark=true, ArrayList=true}, -- 只有显式 true 的项目启动
    Options={Watermark={Label="My client"}, FOV={Value=95}},
})
```

同一 UI 再次 Attach 返回已有控制器；不会重复创建图层。`CreateControls` 每个控制器只能调用一次。可以给它传 `{Prefix="my-visuals"}` 修改控制模块 ID 前缀，默认是 `visuals/<Feature>`。

| 接口 | 作用 |
|---|---|
| `Visuals:GetFeatures()` | 返回支持的功能名数组 |
| `Visuals:Attach(ui, options?)` | 创建可选视觉控制器 |
| `visuals:SetEnabled(name, bool)` | 单独开关功能，可链式调用 |
| `visuals:IsEnabled(name)` | 查询功能是否启用 |
| `visuals:Configure(name, options)` | 校验并应用配置，可链式调用 |
| `visuals:GetState()` | 返回 Enabled、Options 和 LastError 快照 |
| `visuals:CreateControls(category, options?)` | 可选的现成 Render 菜单 |
| `visuals:SetTarget(player / model / part / nil)` | 由接入者指定 TargetHUD 目标 |
| `visuals:SetViewTarget(player / model / part / nil)` | 单独指定 RemoteView 观察目标；nil 恢复本机视角 |
| `visuals:GetViewTarget()` | 查询当前选择的观察目标 |
| `visuals:CycleViewTarget(1 / -1)` | 在当前存活玩家间切换下一个 / 上一个，返回选中玩家；没有候选时返回 nil |
| `visuals:ClearBreadcrumbs()` | 立即清空已显示的移动轨迹，不关闭功能 |
| `visuals:Notify(title, body, options?)` | 仅当 Notifications 开启时显示通知，返回是否接受 |
| `visuals:Destroy()` | 仅卸载视觉扩展，保留 ClickGUI |

Destroy 后原 Render 菜单行仍存在，回调不再执行。需要重新创建整套控制菜单时销毁旧 UI 并创建新的实例。UI Destroy 时扩展会自动卸载。

## 支持的视觉功能

这些是 Roblox 的对应实现，借鉴水影常见视觉模块的组织和显示方式；不包含 Minecraft 代码或游戏专有资源。

| 功能名 | 行为 | 主要配置（默认值） |
|---|---|---|
| Watermark | 左上角名称和实测 FPS | Label="FLOAT", Position=UDim2.fromOffset(16,70) |
| ArrayList | 右上角已开启模块，按文字宽度排序 | MaxRows=24, Position=UDim2.new(1,-16,0,70) |
| Notifications | 模块开关通知与接入者消息，最多四条 | Duration=3 秒 |
| TargetHUD | 由 SetTarget 提供目标的名称与实时血量 | Position=UDim2.new(0.5,0,1,-48) |
| Keystrokes | WASD / 空格 / 左右键与 CPS | ShowCPS=true, Position=UDim2.new(0,16,1,-16) |
| Crosshair | 屏幕中心四线准星 | Size=7, Gap=4, Thickness=2 |
| ESP | 已复制角色的屏幕方框或角框与血条 | Style="Box" / "Corner", HealthBar=true |
| NameTags | 名称、血量与摄像机距离 | ShowDistance=true, ShowHealth=true |
| Tracers | 从屏幕底部/中心/光标连到角色 | Origin="Bottom" / "Center" / "Mouse" |
| Chams | Roblox 原生 Highlight | ThroughWalls=false, FillTransparency=0.7 |
| Breadcrumbs | 自身移动轨迹，原生 Trail + 两个 Attachment | Lifetime=5, Width=0.18, Offset=-2.5, MaxLength=100, Transparency=0.15 |
| RemoteView | CameraSubject 切换观察指定玩家/角色/部件 | 无自动选人；使用 SetViewTarget 或菜单的上一个/下一个选择 |
| Fullbright | 明亮环境与关闭阴影 | Brightness=3 |
| Ambience | 环境光、时间和雾 | ClockTime=14, Ambient, OutdoorAmbient, FogEnd=100000 |
| FOV | 当前相机视野 | Value=90，允许 30–120 |

ESP / NameTags / Tracers / Chams 均支持 `MaxDistance=1000` 和 `EnemiesOnly=true`。距离单位为 Roblox studs，不换算 Minecraft 方块或米。旁观/未设队伍玩家按实际 Team 和 Neutral 判断，LocalPlayer 自身始终排除。

Crosshair / ESP / Tracers / Chams / Breadcrumbs 支持 `Color=Color3` 和 `UseTheme=true`。Configure 单独传 Color 时会自动切换为固定颜色；传 `{UseTheme=true}` 恢复跟随 UI 强调色。Chams 默认遮挡模式，需要显式设置 ThroughWalls=true 才切到 AlwaysOnTop。

```lua
visuals:Configure("ESP", {Style="Corner", MaxDistance=500, EnemiesOnly=true})
visuals:SetEnabled("ESP", true)
visuals:Configure("Tracers", {Origin="Center", Color=Color3.fromRGB(200,160,255)})
visuals:SetEnabled("Tracers", true)
visuals:SetTarget(targetPlayer) -- 不扫描或选择战斗目标
visuals:SetEnabled("TargetHUD", true)
visuals:SetEnabled("Notifications", true)
visuals:Notify("Loaded", "My modules are ready", {Duration=3})
```

### Breadcrumbs

```lua
visuals:Configure("Breadcrumbs", {
    Lifetime=5,       -- 0.1–20 秒
    Width=0.18,       -- 0.02–2 studs
    Offset=-2.5,      -- 相对 HumanoidRootPart 的垂直偏移，-10–10
    MaxLength=100,   -- 1–1000 studs
    Transparency=0.15,
    UseTheme=true,
})
visuals:SetEnabled("Breadcrumbs", true)
visuals:ClearBreadcrumbs()
```

原生 Trail 由引擎保留历史与渐隐，Lua 只检查当前角色和配置。死亡、重生、根部件或所属轨迹实例被移除时清理/重建自己的实例。关闭和卸载时移除 Trail 与两个 Attachment，不改变角色已有的轨迹或属性。

### RemoteView

```lua
visuals:SetViewTarget(otherPlayer) -- 选择目标不会自动启用功能
visuals:SetEnabled("RemoteView", true)
visuals:CycleViewTarget(1)        -- 下一个存活玩家，按 Name 排序
visuals:CycleViewTarget(-1)       -- 上一个
visuals:SetViewTarget(nil)       -- 回本机视角，功能可保持开启等待新目标
visuals:SetEnabled("RemoteView", false)
```

RemoteView 与 TargetHUD 使用不同的目标接口。菜单提供 Next player / Previous player / Local view，目标也可由脚本直接提供。功能只切换 CameraSubject 与 CameraType，不移动角色，不调用远程，也不代表读取其他玩家屏幕。

选中玩家死亡、角色暂时未复制或目标离开时恢复本机视角；同一玩家重生后可继续观察，玩家离开则清空选择。保存并恢复游戏最新的相机基线，处理本机重生及 CurrentCamera 更换；与 FOV 独立开关，关闭观察不会撤销仍启用的 FOV。StreamingEnabled 下远处目标未复制时可能暂不可观察。

仅绘制当前客户端可访问的角色，处理角色消失、重生、离开、距离过滤和相机更换。不猜测游戏对象协议。ESP 等屏幕图形用原生 GuiObject，Chams 用原生 Highlight，不依赖 Drawing / getgc / hook。

Fullbright 与 Ambience 重叠时 Ambience 的指定属性优先。活动期间会记录游戏对相关属性的最新修改；停用后恢复最新游戏基线，不覆盖扩展已不再拥有的外部值。FOV 对新旧相机分别保存与恢复。环境功能使用属性事件，单独启用它们不注册逐帧扫描。实体更新限制为约 20 Hz，成员列表约 2 Hz，HUD 约 20 Hz；FPS 使用实际帧采样。禁用所有动态显示后释放 RenderStepped 监听。

没有 attach 视觉扩展时主库不访问 Lighting、不枚举玩家、不创建 Highlight。实际字体、渲染、StreamingEnabled 对象可见性及执行器能力仍需要在 Roblox 里验证。
