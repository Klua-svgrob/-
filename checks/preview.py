"""Render mock-exported native GUI geometry; this is not a Roblox screenshot."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
scene = json.loads((HERE / "scene.json").read_text(encoding="utf-8"))
width, height = scene["width"], scene["height"]
image = Image.new("RGBA", (width, height))
draw = ImageDraw.Draw(image)
for y in range(height):
    t = y / height
    draw.line((0, y, width, y), fill=(round(35-17*t), round(45-22*t), round(60-28*t), 255))
for x in range(-width, width*2, 88):
    draw.line((width/2+(x-width/2)*0.12, 420, x, height), fill=(45, 56, 70, 255), width=1)
for y in [440, 468, 504, 550, 612, 696, 805]:
    draw.line((0,y,width,y), fill=(45,56,70,255), width=1)

font_dir = Path("C:/Windows/Fonts")
fonts = {}
def font(size, bold=False):
    key = size, bold
    if key not in fonts:
        fonts[key] = ImageFont.truetype(str(font_dir / ("msyhbd.ttc" if bold else "msyh.ttc")), max(8, round(size)))
    return fonts[key]
def rgb(values):
    return tuple(max(0,min(255,round(v*255))) for v in values)
for node in scene["nodes"]:
    x,y,w,h = (node[k] for k in ("x","y","w","h"))
    if w <= 0 or h <= 0:
        continue
    if node["opacity"] > 0:
        overlay = Image.new("RGBA", image.size)
        painter = ImageDraw.Draw(overlay)
        fill = rgb(node["background"]) + (round(node["opacity"]*255),)
        painter.rounded_rectangle((round(x),round(y),round(x+w),round(y+h)), radius=node["radius"], fill=fill)
        image = Image.alpha_composite(image, overlay)
    if node.get("stroke"):
        ImageDraw.Draw(image).rounded_rectangle((round(x),round(y),round(x+w),round(y+h)), radius=node["radius"], outline=rgb(node["strokeColor"])+(190,), width=max(1,round(node["stroke"])))
    if node.get("text"):
        face = font(node["size"], node.get("bold",False))
        text = node["text"].replace("\n", " ")
        painter = ImageDraw.Draw(image)
        while text and painter.textlength(text, font=face)>w-1:
            text = text[:-2]+"…" if len(text)>2 else ""
        box = painter.textbbox((0,0),text,font=face)
        tw,th = painter.textlength(text,font=face),box[3]-box[1]
        tx = x if node["align"]=="left" else (x+w-tw if node["align"]=="right" else x+(w-tw)/2)
        painter.text((round(tx),round(y+(h-th)/2-box[1])), text, font=face, fill=rgb(node["textColor"])+(255,))
ImageDraw.Draw(image).text((width-425,height-29), "原生 UI 布局预览 · 非 Roblox 实机截图", font=font(11), fill=(133,149,171,255))
image.convert("RGB").save(HERE / "preview.png")
print("Saved native UI layout preview")
