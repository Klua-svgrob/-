"""Create a whitelisted GitHub-ready source ZIP; never includes local backups."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import subprocess
import sys

ROOT=Path(__file__).resolve().parent
subprocess.run([sys.executable,str(ROOT/"build.py")],check=True)
FILES=["ui.lua","visuals.lua","example.lua","visuals.example.lua","demo.lua","visuals-demo.lua",
       "demo.luau","visual-demo.luau","build.py","package.py","README.md","API.md","LICENSE","CHANGELOG.md",".gitignore",
       "checks/run.py","checks/native-mock.luau","checks/cases.luau","checks/visual-fixture.luau","checks/visual-cases.luau",
       "checks/export.luau","checks/preview.py","checks/preview.png","checks/results.json"]
output=ROOT.parent/"FLOAT-ClickGUI-1.2.0.zip"
with ZipFile(output,"w",ZIP_DEFLATED) as archive:
    for name in FILES:
        file=ROOT/name
        if not file.is_file():
            raise FileNotFoundError(name)
        archive.write(file,arcname="FLOAT-ClickGUI/"+name)
print(f"Packaged {len(FILES)} files: {output.name}")
