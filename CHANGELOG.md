# Changelog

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
