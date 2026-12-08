"""Build shots/ from raw/ captures: stills (full size) and GIFs (half size)."""
import glob, os, sys
from PIL import Image, ImageDraw
L = "/tmp/modellooks/riglab"; R = f"{L}/raw"; S = f"{L}/shots"; os.makedirs(S, exist_ok=True)
def still(src, dst, crop=None, scale=1.0):
    im = Image.open(f"{R}/{src}").convert("RGB")
    if crop: im = im.crop(crop)
    if scale != 1.0: im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
    im.save(f"{S}/{dst}"); print(dst, im.size)
def gif(prefix, first, last, dst, ms, scale=0.5, crop=None):
    fs = sorted(glob.glob(f"{R}/{prefix}_*.png"))[first - 1:last]
    frames = []
    for f in fs:
        im = Image.open(f).convert("RGB")
        if crop: im = im.crop(crop)
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        tag = "REMA rig, flat mirror capture - not QZD, not a headset"
        d.rectangle([0, im.height - 14, 6 * len(tag) + 8, im.height], fill=(0, 0, 0))
        d.text((4, im.height - 13), tag, fill=(230, 230, 230))
        frames.append(im.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
    frames[0].save(f"{S}/{dst}", save_all=True, append_images=frames[1:], duration=ms, loop=0, optimize=False)
    print(dst, len(frames), "frames", os.path.getsize(f"{S}/{dst}") // 1024, "KB")
still("A1_21.png", "a_outline.png")
gif("A1", 1, 30, "a_outline_spin.gif", 365, crop=(180, 250, 1420, 700), scale=0.55)
still("B2_47.png", "b_hitflash_before.png"); still("B2_48.png", "b_hitflash_flash.png")
gif("B2", 38, 58, "b_hitflash.gif", 165, crop=(180, 250, 1420, 640), scale=0.55)
still("C3_05.png", "c_tieraura.png")
gif("C3", 1, 40, "c_tieraura_pulse.gif", 234, crop=(180, 220, 1420, 660), scale=0.55)
still("D4_058.png", "d_death_mid.png"); still("D4_061.png", "d_death_late.png"); still("G9_2.png", "d_dissolve_steps.png")
gif("D4", 44, 82, "d_death.gif", 166, crop=(150, 60, 1386, 720), scale=0.55)
still("E5_2.png", "e_recolour.png")
still("E5_2.png", "e_recolour_zoom.png", crop=(130, 290, 1410, 540))
still("F6_3.png", "f_powerup_levels.png")
gif("F7", 18, 60, "f_powerup_cycle.gif", 312, crop=(300, 150, 1236, 750), scale=0.6)
