"""Frames raw app screenshots for Google Play (1080x1920) and draws the
feature graphic (1024x500).

Raw shots come from test/timecard_screens_test.dart (STORE_SHOTS=1).
Usage: python3 frame_shots.py <raw_dir> <fonts_dir> <out_dir>
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

raw, fonts, out = map(Path, sys.argv[1:4])
out.mkdir(parents=True, exist_ok=True)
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
    W, H = 1080, 1920
    im = Image.new('RGB', (W, H), DESK)
    d = ImageDraw.Draw(im)
    text_c(d, 70, title, bold(66), INK, W)
    text_c(d, 175, sub, reg(38), MUTED, W)
    shot = Image.open(raw / f'store-{key}.png').convert('RGB')
    top = 270
    h = H - top - 40
    w = round(shot.width * h / shot.height)
    shot = shot.resize((w, h), Image.LANCZOS)
    x = (W - w) // 2
    d.rectangle([x - 3, top - 3, x + w + 2, top + h + 2], outline=EDGE, width=3)
    im.paste(shot, (x, top))
    im.save(out / f'{i:02d}-{key}.png', optimize=True)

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
