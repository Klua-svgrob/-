# Changelog

## 1.5.0

- Added default local ContextActionService input priority with Sink for owned menu/module bindings.
- Unified UIS/CAS input state to prevent duplicate toggles and support cancellation, capture and rebinding.
- Added SetExclusiveKeys, SetToggleKey, GetInputRoutingState, IsInputReserved and per-binding SetConsume.
- Pass through text input and menu mouse clicks; release action mappings on failure, disabling and unload.
- A1's own input guards now consult the UI reservation state. This does not filter server traffic or raw input listeners in other scripts.

## 1.4.1

- Fixed the reserved menu key being ignored when Roblox marks input as processed.
- Dispatch menu visibility changes through the captured UI callback context.
- Added menu repeat suppression and focus-loss recovery while preserving text-input and binding-capture priority.

## 1.4.0

- Added a Bind row to normal modules with key capture, clearing and Toggle/Hold/Always modes.
- Added standalone keybind controls, hidden-menu hotkeys, repeat suppression and held-state cleanup.
- Added HEX color controls, dynamic dropdown values and correct layout cleanup for removed rows.
- Migrated A1/1.lua to the embedded FLOAT UI through a compatibility adapter, keeping gameplay outside the UI initializer unchanged.

## 1.3.0

- Added opt-in Breadcrumbs with a native fading Trail, configurable width/lifetime/length/color and explicit clearing.
- Added RemoteView with a separate view-target API, next/previous player controls, target lifecycle handling and camera baseline restoration.
- Kept RemoteView independent from TargetHUD and FOV, including camera replacement and combined-feature cleanup.
- Removed the hidden-menu launcher; RightShift toggles ClickGUI without leaving an open button.
- Updated API examples, fifteen-feature controls, tests and the direct GitHub upload folder.

## 1.2.0

- Added stable module IDs, GetModule / GetModules, theme snapshots and public lifecycle events.
- Added CreateLayer / RemoveLayer and Dispatch for separately loaded extensions.
- Split visual features into optional visuals.lua. Importing, attaching and creating controls leave all effects disabled.
- Added Watermark, ArrayList, Notifications, TargetHUD, Keystrokes, Crosshair, ESP, NameTags, Tracers, Chams, Fullbright, Ambience and FOV.
- Added explicit control creation and independent extension unloading, with UI-destroy cleanup, lighting/camera restoration and bounded entity tracking.
- Added standalone UI and visual demos, GitHub Raw examples, API reference, MIT license and portable checks.
- Release files sync directly to ui存放/ with sync.py; examples target Klua-svgrob/- on main.

## 1.1.0

- Introduced LiquidBounce-inspired dark ClickGUI, six categories and inline module settings.
- Added left-click toggles, right-click settings, blue highlights and narrow-screen masonry layout.

## 1.0.0

- Initial native floating window library with draggable panels and controls.
