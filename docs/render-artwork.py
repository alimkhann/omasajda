#!/usr/bin/env python3
"""Lay out a native-size cover and crop one-shot wordmarks from captured QML frames."""
import argparse
from collections import Counter
from math import hypot
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter

def mix(first, second, amount):
    return tuple(round(a + (b - a) * amount) for a, b in zip(first, second))

def cover(popup, logo, font_dir, out):
    width, height = 1920, 1080
    canvas = Image.new('RGBA', (width, height))
    canvas.putdata([
        mix((18, 19, 22, 255), (37, 30, 25, 255),
            max(0, 1 - hypot((x - 1400) / 1240, (y - 530) / 950)) ** 1.5)
        for y in range(height) for x in range(width)
    ])
    panel = Image.open(popup).convert('RGBA')
    assert panel.width == 467 and panel.height <= height - 104, panel.size
    x = 1170
    y = (height - panel.height) // 2
    shadow = Image.new('RGBA', canvas.size)
    ImageDraw.Draw(shadow).rectangle((x, y + 10, x + panel.width - 1, y + panel.height + 10), fill=(0, 0, 0, 128))
    canvas = Image.alpha_composite(canvas, shadow.filter(ImageFilter.GaussianBlur(34)))
    canvas.alpha_composite(panel, (x, y))
    box=(x,y,x+panel.width,y+panel.height)
    assert canvas.crop(box).tobytes() == panel.tobytes(), 'App capture was changed'
    mark = Image.open(logo).convert('RGBA')
    mark = mark.crop(mark.getbbox())
    mark = mark.resize((223, round(223 * mark.height / mark.width)), Image.Resampling.LANCZOS)
    alpha = mark.getchannel('A')
    mark = Image.new('RGBA', mark.size, '#e9b476')
    mark.putalpha(alpha)
    left = 240
    canvas.alpha_composite(mark, (left, 309))
    d = ImageDraw.Draw(canvas)
    heading = ImageFont.truetype(str(font_dir / 'NotoSans-Medium.ttf'), 80)
    detail = ImageFont.truetype(str(font_dir / 'NotoSans-Regular.ttf'), 31)
    d.text((left-4, 397), 'Prayer times', font=heading, fill='#f3eee8')
    d.text((left-4, 490), 'for Omarchy.', font=heading, fill='#f3eee8')
    d.text((left, 642), 'Next prayer in the bar.', font=detail, fill='#bcb6af')
    d.text((left, 690), 'Full timetable one click away.', font=detail, fill='#bcb6af')
    canvas.convert('RGB').save(out / 'preview.png', optimize=True)
    canvas.convert('RGB').resize((480,270),Image.Resampling.LANCZOS).save(out / 'marketplace-card-check.png')
    print(f'Marketplace cover {width}×{height}; actual popup {panel.width}×{panel.height}, unchanged pixel-for-pixel at {x},{y}.')

def wordmark(source, output):
    box = (9, 60, 100, 87)
    def read_frame(number):
        return Image.open(source / f'wordmark-{number:03}.png').convert('RGB').crop(box)
    base=read_frame(0)
    background, ink = [p[0] for p in Counter(base.get_flattened_data()).most_common(2)]
    spread = sum((front-back)**2 for front,back in zip(ink,background))
    assert spread>10000
    mask = Image.new('L', base.size)
    def alpha(value):
        a = sum((channel-back)*(front-back) for channel,front,back in zip(value,ink,background)) / spread
        return min(1,max(0,a))
    alphas=[alpha(v) for v in base.get_flattened_data()]
    mask.putdata([255 if a>=0.43 else 0 for a in alphas])
    transparent=mask.point(lambda x: 255-x)
    def unmatte(color,a):
        if a<0.43: return background
        return tuple(round(min(255,max(0,bg+(px-bg)/a))) for px,bg in zip(color,background))
    frames=[]; timing=[]; old=None
    for index in [*range(51),*range(108,125)]:
        frame=read_frame(index)
        rgb=Image.new('RGB',frame.size)
        rgb.putdata([unmatte(c,a) for c,a in zip(frame.get_flattened_data(),alphas)])
        pixels=rgb.tobytes()
        if pixels==old:
            timing[-1]+=30
            continue
        old=pixels
        p=rgb.quantize(colors=255)
        p.paste(255,(0,0),transparent)
        p=p.resize((182,54),Image.Resampling.NEAREST)
        palette=p.getpalette()
        p.putpalette(palette + [0] * (768 - len(palette)))
        frames.append(p); timing.append(30)
    timing[0]+=180
    timing[-1]+=350
    assert len(frames)>16
    frames[0].save(output,save_all=True,append_images=frames[1:], duration=timing,
                   optimize=False,transparency=255,disposal=2)
    check=Image.open(output)
    assert check.n_frames>16 and 'loop' not in check.info and check.info['transparency']==255
    print(f'{output.name}: {check.n_frames} frames, plays once, transparent.')

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--popup',type=Path,required=True)
parser.add_argument('--logo',type=Path,required=True)
parser.add_argument('--dark-frames',type=Path,required=True)
parser.add_argument('--light-frames',type=Path,required=True)
parser.add_argument('--output',type=Path,required=True)
parser.add_argument('--font-dir',type=Path,default=Path('/usr/share/fonts/noto'))
args=parser.parse_args()
args.output.mkdir(parents=True,exist_ok=True)
cover(args.popup,args.logo,args.font_dir,args.output)
wordmark(args.dark_frames,args.output/'wordmark-shimmer-dark.gif')
wordmark(args.light_frames,args.output/'wordmark-shimmer-light.gif')
