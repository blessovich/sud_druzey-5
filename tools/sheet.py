import glob, sys
from PIL import Image, ImageDraw
files = sorted(glob.glob(sys.argv[1] + "/*.png"))
cols, w, h = 5, 376, 400
sheet = Image.new("RGB", (cols * w, h * ((len(files) + cols - 1) // cols)), "white")
for i, f in enumerate(files):
    im = Image.open(f).convert("RGB").resize((w, h))
    ImageDraw.Draw(im).text((8, 8), f.split("/")[-1][:-4], fill="white")
    sheet.paste(im, (i % cols * w, i // cols * h))
sheet.save(sys.argv[2])
