# fitsheet2.py <body 1|2> <out> : the named sheet of every outfit, from fitshots/
import sys, re, glob
from PIL import Image, ImageDraw, ImageFont
names = re.findall(r'^    \("([^"]+)", "', open("/home/claude/rsq_ubqseries/Companion/tools/outfits.py").read(), re.M)
fs = sorted(glob.glob("/home/claude/rigdata/fitshots/%s_*.png" % sys.argv[1]))
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 10; cw = 180; im0 = Image.open(fs[0]); ch = int(cw * im0.size[1] / im0.size[0]); lab = 24
rows = (len(fs) + cols - 1) // cols
sheet = Image.new("RGB", (cols * cw, rows * (ch + lab)), (16, 16, 20)); dr = ImageDraw.Draw(sheet)
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 14)
for k, f in enumerate(fs):
    x, y = (k % cols) * cw, (k // cols) * (ch + lab)
    sheet.paste(Image.open(f).resize((cw, ch), Image.LANCZOS), (x, y)); n = names[int(f[-6:-4])].split(" (")[0]
    dr.text((x + (cw - dr.textlength(n, font=font)) / 2, y + ch + 3), n, fill=(235, 235, 235), font=font)
sheet.save(sys.argv[2]); print(len(fs), sheet.size)
