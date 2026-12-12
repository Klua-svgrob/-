"""Build and sync GitHub-ready files to a folder, without creating archives."""
from pathlib import Path
import argparse
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent
FILES = [
    "ui.lua", "visuals.lua", "example.lua", "visuals.example.lua", "demo.lua", "visuals-demo.lua",
    "demo.luau", "visual-demo.luau", "build.py", "sync.py", "README.md", "API.md", "LICENSE", "CHANGELOG.md", ".gitignore",
    "checks/run.py", "checks/native-mock.luau", "checks/cases.luau", "checks/visual-fixture.luau", "checks/visual-cases.luau",
    "checks/export.luau", "checks/preview.py", "checks/preview.png", "checks/results.json",
]
parser = argparse.ArgumentParser(description="Sync FLOAT files to the GitHub upload folder")
parser.add_argument("--output", type=Path, default=ROOT / "ui存放")
parser.add_argument("--check", action="store_true", help="Check files without rebuilding or copying")
args = parser.parse_args()
destination = args.output.resolve()
if destination == ROOT:
    parser.error("Output must differ from the source directory")
if not args.check:
    subprocess.run([sys.executable, str(ROOT / "build.py")], check=True)
for name in FILES:
    source = ROOT / name
    target = destination / name
    if not source.is_file():
        raise FileNotFoundError(name)
    if not args.check:
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
    if not target.is_file() or target.read_bytes() != source.read_bytes():
        raise SystemExit(f"Out of sync: {name}")
print(f"{'Verified' if args.check else 'Updated'} {len(FILES)} files in {destination.name}")
