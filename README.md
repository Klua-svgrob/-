# FLOAT · 水影风格 ClickGUI 1.5

可上传 GitHub 的 Roblox / Luau 原生 UI 库。**主 UI 和视觉扩展分开**：只需要界面时加载 `ui.lua`；需要视觉功能时另加载 `visuals.lua`，由使用者逐项启用。库自身不下载外部脚本、字体或素材。

![ClickGUI 布局预览](checks/preview.png)

预览为原生 UI 属性导出的布局示意，不是 Roblox 实机截图。

## 直接体验

- `demo.lua`：独立 UI 示例。根工作区的「多悬浮窗瀑布UI.lua」也是这个版本。
- `visuals-demo.lua`：独立可选视觉示例，Render 中包含十五个真实视觉开关，初始全部关闭。
- `example.lua`：GitHub Raw 加载主 UI 的最小示例。
- `visuals.example.lua`：GitHub Raw 加载主 UI，再单独选择视觉扩展的示例。

执行器中直接运行 demo 文件即可，不必先加载库。Roblox Studio 接入请把 `ui.lua` / `visuals.lua` 放入 ModuleScript，使用 require，参见 [API.md](API.md)。

## GitHub 上传与引用

仓库：[Klua-svgrob/-](https://github.com/Klua-svgrob/-)，默认分支为 `main`。本地发布文件直接放在 `原生悬浮窗UI/ui存放/`，上传时把这个目录里的文件和 checks 子目录放到仓库根目录，不要再套一层 ui存放 文件夹。

`example.lua`、`visuals.example.lua` 和下面示例已使用该仓库的 Raw 地址。最低必需文件为 `ui.lua`，需要视觉功能时额外上传 `visuals.lua`；建议一并上传文档、示例和 LICENSE。稳定发布可把 main 换成已创建的版本 tag 或 commit SHA。本地更新不会自动推送到 GitHub。

```lua
local BASE = "https://raw.githubusercontent.com/Klua-svgrob/-/main/"
local UI = loadstring(game:HttpGet(BASE.."ui.lua"))()
local ui = UI:Create({Title="My client", Columns=6})
local render = ui:CreatePanel({Id="render", Title="Render"})

-- 可选：不需要视觉功能时，整段省略。
local Visuals = loadstring(game:HttpGet(BASE.."visuals.lua"))()
local visuals = Visuals:Attach(ui) -- 所有功能默认关闭
visuals:CreateControls(render)    -- 只添加菜单，仍不开启任何功能

ui:Finish()
```

只用 UI 时不必下载、Attach 或配置 Visuals。Attach 本身不会创建视觉图层、改变光照/FOV或注册逐帧回调。CreateControls 也只生成关闭的开关；使用者点击开关或显式调用 SetEnabled 才启用对应功能。

## 独立视觉接口

参考水影常见视觉模块，按 Roblox 对象与单位实现，不包含 Minecraft 原始代码或资源。

| 功能 | 实现 |
|---|---|
| Watermark / ArrayList | 水印、FPS、按文字宽度排序的实际启用模块列表 |
| Notifications | 模块切换提醒、自定义消息、超时退出、最多四条 |
| TargetHUD | 接入者指定目标的名称、实时血量与血条 |
| Keystrokes / Crosshair | WASD、空格、左右键、CPS 与可调准星 |
| ESP / NameTags / Tracers | 方框/角框、名称、血量、距离和连线 |
| Chams | 原生 Highlight，遮挡/显式穿透显示与透明度设置 |
| Breadcrumbs | 自身移动轨迹线，可调宽度、保留时间、长度和颜色，支持清空 |
| RemoteView | 观察指定玩家，可切上一个/下一个，返回本机视角并恢复相机 |
| Fullbright / Ambience / FOV | 光照、环境光/时间/雾、当前相机视野 |

```lua
visuals:SetEnabled("Watermark", true)
visuals:Configure("Watermark", {Label="My client"})
visuals:SetEnabled("ArrayList", true)
visuals:Configure("ESP", {Style="Corner", MaxDistance=500})
visuals:SetEnabled("ESP", true)

-- 目标由你的脚本选择；TargetHUD 不自行索敌。
visuals:SetTarget(targetPlayer)
visuals:SetEnabled("TargetHUD", true)

visuals:SetEnabled("Breadcrumbs", true)
visuals:Configure("Breadcrumbs", {Lifetime=5, Width=0.18, MaxLength=100})
visuals:SetViewTarget(otherPlayer) -- 与 TargetHUD 的目标分开
visuals:SetEnabled("RemoteView", true)
-- 也可在 RemoteView 设置中选择 Next player / Previous player / Local view。

-- 单独卸载视觉层，保留 UI。
visuals:Destroy()
```

视觉 HUD 在隐藏 ClickGUI 后继续显示；UI 卸载时自动清理视觉扩展。禁用动态显示后移除帧回调。Fullbright / Ambience / FOV 关闭时恢复游戏基线，支持光照变化、角色重生与相机更换。绘制只使用客户端已复制的角色；默认最多 48 人、约 20Hz 更新。完整配置、事件、稳定模块 ID 和扩展生命周期见 [API.md](API.md)。

## 界面操作

参考 Minecraft 水影（LiquidBounce）常见的分类 ClickGUI：深色半透明面板、蓝色标题细线、紧凑的纵向模块列表、启用时整行高亮，接近直角的边缘。默认六列 Combat / Movement / Player / Render / World / Misc。窄屏自动减少列数，换行时仍按最短列排布，各窗口可独立拖动。

模块左键开启/关闭，右键展开/收起参数。参数区域位于模块行下方，展开后带动后续条目和瀑布布局更新；触屏也可点击行右侧 + / −。分类标题左键拖动，右键折叠；分类 × 仅隐藏该分类。

右键设置第一行是 **Bind**：点击键位后按新键；Esc 取消，Backspace / Delete 清除。点击旁边模式切换 Toggle / Hold / Always。支持鼠标左/右/中键；菜单隐藏后模块快捷键继续工作，输入文本时不触发。RightShift 默认预留给菜单。`module:SetKeybind("K","Toggle")` 可以由脚本设置，`Keybind=false` 可以不创建这一行。

默认启用本地快捷键优先处理：通过 ContextActionService 以 10000 优先级接收菜单键和已绑定功能键，返回 Sink 阻止较低优先级动作继续处理。录入新键时也临时优先接收输入；清除、改绑或卸载会释放对应映射。UI 与动作回调共享去重状态，不会因为两个入口都收到同一次输入而切换两次。输入框打字时放行；菜单显示时鼠标绑定暂停，保留正常点击控件。

这是本地动作系统的输入处理，不是网络防火墙：不能拦截其他脚本直接监听 UserInputService、IsKeyDown 轮询或自行发送的 RemoteEvent / RemoteFunction，不能保证服务器永远收不到相关消息。ContextActionService 不可用时保留 UI 快捷键，并可通过 GetInputRoutingState 查询实际状态。

拖动后进入自由摆放。底部“排布”恢复自动布局，“恢复”找回隐藏分类，“—”隐藏工作台，底部 × 完全卸载。**默认 RightShift 显示/隐藏**，隐藏后不留任何“ClickGUI / 打开”按钮，再按 RightShift 恢复。文本输入时忽略快捷键。完全卸载后需要重新运行脚本。

UI 示例中 Render → ClickGUI 默认展开，可切换水影蓝 / 紫罗兰 / 石墨 / 雾白，调节不透明度、列数和间距。UI 示例的模块只展示界面状态；真实可选视觉功能在 `visuals.lua` / `visuals-demo.lua` 中，其他业务功能由 Callback 接入。

支持开关、滑块、内联下拉框、按钮和文本框；初始值不触发回调。支持鼠标与单指触摸拖动，失焦或松开后结束操作。显示时释放鼠标，隐藏或卸载时恢复原鼠标状态，重复运行先清理上一份。1.0 版的源文件保存在 backups/float-1.0。

挂载依次尝试 gethui()、CoreGui、PlayerGui，分别检查调用和设置 Parent 是否成功。视觉图层沿用主 UI 选中的挂载位置。普通 Studio 测试时可通过 PlayerGui 回落。

## 接入

`ui.lua` 返回 Library，`visuals.lua` 返回可选 Visuals。`demo.luau` 与 `visual-demo.luau` 是两个示例源。`build.py` 生成独立的 demo.lua / visuals-demo.lua。若使用 readfile，先把源码放进执行器可访问的 workspace。

```lua
local Library = loadstring(readfile("ui.lua"))()
local ui = Library:Create({Title="我的 ClickGUI", Columns=6, Theme="水影蓝"})
local panel = ui:CreatePanel({Title="Render"})
local module = panel:AddModule({Text="MyModule", Default=false,
    Callback=function(value) print(value) end})
module:AddToggle({Text="开启选项", Default=true})
module:AddSlider({Text="数值", Min=0, Max=100, Default=50,
    Callback=function(value) print(value) end})
module:AddDropdown({Text="模式", Values={"A","B","C"}, Default="A"})
module:AddTextBox({Text="备注", Multiline=true})
module:SetExpanded(true)
ui:Finish()
```

模块支持 `:Set(value, silent)`、`:SetExpanded(bool)`，以及上面各类 Add 控件方法。也可以直接在分类 panel 上添加普通控件。控件返回的对象支持 `:Set(value, silent)`，按钮支持 `:SetText(text)`，Label 支持 `:Set(text)`；`silent=true` 时不调用回调。分类支持 `:SetCollapsed(bool)`、`:SetVisible(bool)`；ui 支持 `:Reflow(true)`、`:RestoreAll()`、`:ExpandAll()`、`:SetTheme("紫罗兰")`、`:SetTransparency(0.12)`、`:SetVisible(bool)` 与 `:Destroy()`。

界面为可用示例，游戏内实际字体、渲染、触屏和执行器能力需要在 Roblox 中确认。

## 验证

在仓库根目录运行：

```text
python build.py
python checks/run.py
python sync.py
```

`sync.py` 重新构建示例后，把白名单内文件直接更新到同目录的 `ui存放/`，不创建 ZIP，不删除目标目录中额外的文件。可用 `--output PATH` 指定目录，用 `--check` 检查目录与源文件是否一致。测试需要 `luau` 和 `luau-compile` 在 PATH 中，或设置 `LUAU_DIR` 指向存放这两个程序的目录。Windows 使用对应 `.exe`。本地原工作区已有 Luau CLI 时会自动复用；发布文件不包含编译器。

当前通过 235 项 UI 检查、100 项视觉接口/恢复检查及 7 项编译检查。新增检查覆盖高优先级 Sink、普通游戏动作放行、双入口去重、录入与改绑释放、Hold 取消、单键放行、失败恢复和卸载清理。原有视觉与清理检查继续通过。尚未在 Roblox 实机中验证。

`checks/scene.json` 导出模拟器中实际创建的原生 GUI 属性；`python checks/preview.py` 使用 Pillow 与 Windows 字体生成预览，字体为近似替代，背景为示意网格。重新运行测试后可以重新生成 scene.json，发布目录不包含该中间文件。

## 许可证

MIT，见 [LICENSE](LICENSE)。这是独立实现的 Roblox UI，视觉风格受 LiquidBounce 分类界面启发，不是 LiquidBounce 官方项目，也未复制其源代码、标志或素材。
