"""Frames raw app screenshots for the stores.

Google Play: 1080x1920 plus the feature graphic (1024x500), from raw shots made
with STORE_SHOTS=1. App Store: pass a size, e.g. 1320x2868 (6.9") or 1284x2778
(6.5"), with raw shots made with STORE_SHOTS=ios; no feature graphic.
Raw shots come from test/timecard_screens_test.dart.
Usage: python3 frame_shots.py <raw_dir> <fonts_dir> <out_dir> [WxH]
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

raw, fonts, out = map(Path, sys.argv[1:4])
out.mkdir(parents=True, exist_ok=True)
SIZE = tuple(map(int, sys.argv[4].split('x'))) if len(sys.argv) > 4 else (1080, 1920)
K = SIZE[0] / 1080  # type and spacing scale
DESK, EDGE, INK, MUTED, PRINT = '#E6EBEF', '#C9D3DC', '#0F2438', '#4F6072', '#0277BD'
bold = lambda s: ImageFont.truetype(str(fonts / 'IBMPlexSansArabic-Bold.ttf'), s)
reg = lambda s: ImageFont.truetype(str(fonts / 'IBMPlexSansArabic-Regular.ttf'), s)

CAPTIONS = [
    ('1-card', 'اختم دخولك وخروجك بلمسة', 'بالموقع أو ببطاقة NFC، وأسبوعك أمامك'),
    ('2-month', 'شهرك كله في صفحة', 'الحضور والتأخير والإجازات يوماً بيوم'),
    ('3-requests', 'طلباتك وتواقيعها', 'اعرف عند من طلبك الآن'),
    ('4-leave', 'طلب إجازة في دقيقة', 'رصيدك وأيام العمل محسوبة قبل الإرسال'),
    ('5-salary', 'قسيمة راتبك واضحة', 'الاستحقاقات والاستقطاعات والصافي'),
    ('6-overtime', 'ساعاتك الإضافية بالدقيقة', 'كشف شهري وسجل يومي'),
]

def text_c(d, y, s, font, fill, W):
    w = d.textlength(s, font=font, direction='rtl', language='ar')
    d.text(((W - w) / 2, y), s, font=font, fill=fill, direction='rtl', language='ar')

for i, (key, title, sub) in enumerate(CAPTIONS, 1):
    W, H = SIZE
    im = Image.new('RGB', (W, H), DESK)
    d = ImageDraw.Draw(im)
    text_c(d, 70 * K, title, bold(round(66 * K)), INK, W)
    text_c(d, 175 * K, sub, reg(round(38 * K)), MUTED, W)
    shot = Image.open(raw / f'store-{key}.png').convert('RGB')
    top = round(270 * K)
    h = H - top - round(40 * K)
    w = round(shot.width * h / shot.height)
    if w > W - 80 * K:  # tall canvases: fit by width, centred below the caption
        w = round(W - 80 * K)
        h = round(shot.height * w / shot.width)
        top += (H - top - round(40 * K) - h) // 2
    shot = shot.resize((w, h), Image.LANCZOS)
    x = (W - w) // 2
    d.rectangle([x - 3, top - 3, x + w + 2, top + h + 2], outline=EDGE, width=3)
    im.paste(shot, (x, top))
    im.save(out / f'{i:02d}-{key}.png', optimize=True)

if SIZE != (1080, 1920):
    print('done')
    sys.exit()

# Feature graphic 1024x500: logo, name and one line, on the desk colour.
W, H = 1024, 500
fg = Image.new('RGB', (W, H), DESK)
d = ImageDraw.Draw(fg)
icon = Image.open(Path(__file__).resolve().parents[1] / 'play-icon-512.png').convert('RGB')
icon = icon.resize((260, 260), Image.LANCZOS)
d.rectangle([W - 120 - 260 - 3, 120 - 3, W - 120 + 2, 380 + 2], outline=EDGE, width=3)
fg.paste(icon, (W - 120 - 260, 120))
right = W - 120 - 260 - 50
def text_r(y, s, font, fill):
    w = d.textlength(s, font=font, direction='rtl', language='ar')
    d.text((right - w, y), s, font=font, fill=fill, direction='rtl', language='ar')
d.text((right - d.textlength('Match HR', font=bold(84)), 120), 'Match HR', font=bold(84), fill=INK)
text_r(240, 'بطاقة دوامك على جوالك', bold(44), INK)
d.line([(right - d.textlength('بطاقة دوامك على جوالك', font=bold(44), direction='rtl', language='ar'), 312), (right, 312)], fill=PRINT, width=4)
text_r(330, 'البصمة، الإجازات، الطلبات والراتب', reg(32), MUTED)
fg.save(out.parent / 'feature-graphic-1024x500.png', optimize=True)
print('done')
