from pathlib import Path
import argparse

parser=argparse.ArgumentParser(description="Build standalone FLOAT examples")
parser.add_argument("--workspace-entry",action="store_true",help="Also refresh the parent workspace's Chinese standalone entry")
arguments=parser.parse_args()

directory = Path(__file__).resolve().parent
library = (directory / "ui.lua").read_text(encoding="utf-8")
demo = (directory / "demo.luau").read_text(encoding="utf-8")
source = "-- FLOAT · 水影风格 ClickGUI · 多悬浮窗瀑布布局 · 原生 Luau\n"
source += "local Library = (function()\n" + library + "\nend)()\n" + demo
output = directory.parent / "多悬浮窗瀑布UI.lua"
if arguments.workspace_entry:
    output.write_text(source, encoding="utf-8")
(directory / "demo.lua").write_text(source, encoding="utf-8")
visuals = (directory / "visuals.lua").read_text(encoding="utf-8")
visual_demo = (directory / "visual-demo.luau").read_text(encoding="utf-8")
visual_source = "-- FLOAT · 可选视觉扩展示例 · 所有视觉功能默认关闭\n"
visual_source += "local Library=(function()\n" + library + "\nend)()\n"
visual_source += "local Visuals=(function()\n" + visuals + "\nend)()\n" + visual_demo
(directory / "visuals-demo.lua").write_text(visual_source, encoding="utf-8")
print(f"Built demo.lua / visuals-demo.lua; UI demo {len(source.encode('utf-8')):,} bytes")
