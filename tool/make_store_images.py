#!/usr/bin/env python3
"""Frame the real golden captures (test/captures/<lang>_<scene>.png, produced by
test/screenshot_test.dart) into store screenshots: 10 per locale for Google
Play (1080x1920), iPhone 6.7" (1290x2796) and iPad 13" (2064x2752).

No fake UI is drawn: every phone frame contains an actual app capture.
Captions state only verifiable facts (1,111 questions, 388 free = 35% of
each subject capped at 100, mock exams are Pro).

Outputs (committed):
  fastlane/metadata/android/<loc>/images/phoneScreenshots/01..10.png
  store/frames/play/<lang>/01..10.png          (mirror of the Play set)
  store/frames/apple/<lang>/01..10.png         (APP_IPHONE_67 source)
  store/frames/apple-ipad/<lang>/01..10.png    (APP_IPAD_PRO_3GEN_129 source)
Feature graphics and header/search assets already exist per locale and are
not regenerated here.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GOLD = os.path.join(ROOT, "test", "captures")

BG1 = (8, 22, 44)
BG2 = (32, 70, 128)
ACCENT = (255, 201, 51)
FG = (255, 255, 255)
FG2 = (214, 226, 246)
CIRCLE = (58, 66, 52)

# Scene order: the first three are what search results show, so they lead
# with the subject list, an answered question with its explanation, and the
# mock exam.
SCENES = ["library", "answered", "mock", "onboarding", "question",
          "glossary", "examfacts", "stats", "settings", "contrast"]

CAPS = {
    "en": [
        ("1,111 questions, 5 subjects", "Five subjects, each with its own bank"),
        ("See the answer, learn why", "A short explanation under each question"),
        ("Mock exams with a timer", "30 questions from all subjects, like the real exam"),
        ("Made for EKPSS candidates", "Large text and read-aloud questions"),
        ("Clear, readable questions", "Questions in Turkish, like the exam"),
        ("Study cards", "Topic summaries at hand"),
        ("Exam facts", "Based on the official ÖSYM guide"),
        ("Track your progress", "Your accuracy, subject by subject"),
        ("Text size and theme", "Settings for comfortable reading"),
        ("High-contrast theme", "A sharper screen for low vision"),
    ],
    "tr": [
        ("1.111 soru, 5 ders", "Her dersin kendi soru bankası"),
        ("Cevabı gör, nedenini öğren", "Her sorunun altında kısa açıklama"),
        ("Süreli deneme sınavları", "Tüm derslerden 30 soru, gerçek sınav gibi"),
        ("EKPSS adayları için", "Büyük yazı ve sesli okunan sorular"),
        ("Sade ve okunaklı sorular", "Sorular sınavdaki gibi Türkçe"),
        ("Bilgi kartları", "Konu özetleri elinin altında"),
        ("Sınav bilgileri", "ÖSYM kılavuzuna dayalı bilgiler"),
        ("İlerlemeni takip et", "Ders ders doğru oranın"),
        ("Yazı boyutu ve tema", "Rahat okuma için ayarlar"),
        ("Yüksek kontrast tema", "Zor görenler için net ekran"),
    ],
    "ar": [
        ("١١١١ سؤالًا و٥ مواد", "لكل مادة بنك أسئلتها"),
        ("اعرف الإجابة وافهم السبب", "شرح مختصر تحت كل سؤال"),
        ("اختبارات تجريبية بمؤقّت", "٣٠ سؤالًا من كل المواد كالامتحان الحقيقي"),
        ("مصمم لمرشحي EKPSS", "خط كبير وأسئلة تُقرأ صوتيًا"),
        ("أسئلة واضحة ومقروءة", "الأسئلة بالتركية كالامتحان"),
        ("بطاقات المراجعة", "ملخصات المواضيع بين يديك"),
        ("معلومات الامتحان", "مبنية على دليل ÖSYM الرسمي"),
        ("تابع تقدمك", "نسبة صوابك مادة بمادة"),
        ("حجم الخط والمظهر", "إعدادات لقراءة مريحة"),
        ("مظهر عالي التباين", "شاشة أوضح لضعاف البصر"),
    ],
}

PLAY_LOC = {"en": "en-US", "tr": "tr-TR", "ar": "ar"}


def font(lang, bold, size):
    if lang == "ar":
        name = "Almarai-ExtraBold.ttf" if bold else "Almarai-Regular.ttf"
        path = os.path.join(ROOT, "assets", "fonts", "almarai", name)
    else:
        name = "Roboto-Bold.ttf" if bold else "Roboto-Regular.ttf"
        path = os.path.join(ROOT, "test", "fonts", name)
    return ImageFont.truetype(path, size)


def gradient(w, h):
    col = Image.new("RGB", (1, h))
    col.putdata([tuple(round(BG1[i] + (BG2[i] - BG1[i]) * y / max(h - 1, 1))
                       for i in range(3)) for y in range(h)])
    img = col.resize((w, h))
    d = ImageDraw.Draw(img, "RGBA")
    r = int(w * 0.62)
    d.ellipse([w - int(r * 0.55), -int(r * 0.72), w - int(r * 0.55) + r,
               -int(r * 0.72) + r], fill=CIRCLE + (110,))
    return img


def fit_font(lang, bold, text, max_w, start):
    size = start
    while size > 20:
        f = font(lang, bold, size)
        if f.getlength(text) <= max_w:
            return f
        size -= 4
    return font(lang, bold, size)


def frame(lang, scene, title, sub, w, h, phone_w_frac):
    """One framed screenshot: caption block on top, phone capture below."""
    img = gradient(w, h)
    d = ImageDraw.Draw(img)
    rtl = lang == "ar"
    margin = int(w * 0.065)
    max_w = w - 2 * margin
    tf = fit_font(lang, True, title, max_w, int(w * 0.068))
    sf = fit_font(lang, False, sub, max_w, int(w * 0.038))
    y = int(h * 0.045)
    anchor = "ra" if rtl else "la"
    x = w - margin if rtl else margin
    d.text((x, y), title, font=tf, fill=FG, anchor=anchor,
           direction="rtl" if rtl else "ltr")
    y += int(tf.size * 1.45)
    d.text((x, y), sub, font=sf, fill=FG2, anchor=anchor,
           direction="rtl" if rtl else "ltr")
    y += int(sf.size * 1.7)
    rule_w = int(w * 0.11)
    rx = w - margin - rule_w if rtl else margin
    d.rounded_rectangle([rx, y, rx + rule_w, y + max(6, int(h * 0.004))],
                        radius=4, fill=ACCENT)

    shot = Image.open(os.path.join(GOLD, f"{lang}_{scene}.png")).convert("RGB")
    phone_w = int(w * phone_w_frac)
    phone_h = int(phone_w * shot.height / shot.width)
    px = (w - phone_w) // 2
    py = y + int(h * 0.035)
    # Phone bezel: dark rounded rect slightly larger than the capture.
    bezel = max(8, int(w * 0.012))
    radius = int(phone_w * 0.09)
    d.rounded_rectangle([px - bezel, py - bezel, px + phone_w + bezel,
                         py + phone_h + bezel], radius=radius + bezel,
                        fill=(10, 10, 14))
    resized = shot.resize((phone_w, phone_h), Image.LANCZOS)
    mask = Image.new("L", (phone_w, phone_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, phone_w, phone_h],
                                           radius=radius, fill=255)
    img.paste(resized, (px, py), mask)
    return img


def main():
    # The set is the frame plan: every language in CAPS, every scene in SCENES.
    # A missing capture is named below; this is the count of what the set owes,
    # so a language dropped from CAPS fails as loudly as a file that is absent -
    # the store would otherwise get ten frames in two languages and nothing would
    # say a third was owed.
    owed = len(CAPS) * len(SCENES)
    missing = [f"{lang}_{s}.png" for lang in CAPS for s in SCENES
               if not os.path.exists(os.path.join(GOLD, f"{lang}_{s}.png"))]
    if missing:
        print("capture set shrank: %d of %d frames missing from %s: %s"
              % (len(missing), owed, GOLD, ", ".join(missing[:10])))
        print("run: flutter test --tags screenshots test/screenshot_test.dart")
        return 1
    have = [f for f in os.listdir(GOLD) if f.endswith(".png")]
    if len(have) < owed:
        print("capture set shrank: %d captures in %s, %d frames owed"
              % (len(have), GOLD, owed))
        return 1
    print("%d of %d frames present" % (len(have), owed))
    for lang, caps in CAPS.items():
        play_dir = os.path.join(ROOT, "fastlane", "metadata", "android",
                                PLAY_LOC[lang], "images", "phoneScreenshots")
        mirror_dir = os.path.join(ROOT, "store", "frames", "play", lang)
        apple_dir = os.path.join(ROOT, "store", "frames", "apple", lang)
        ipad_dir = os.path.join(ROOT, "store", "frames", "apple-ipad", lang)
        for d in (play_dir, mirror_dir, apple_dir, ipad_dir):
            os.makedirs(d, exist_ok=True)
        for i, (scene, (title, sub)) in enumerate(zip(SCENES, caps), 1):
            name = f"{i:02d}.png"
            frame(lang, scene, title, sub, 1080, 1920, 0.82).save(
                os.path.join(play_dir, name))
            frame(lang, scene, title, sub, 1080, 1920, 0.82).save(
                os.path.join(mirror_dir, name))
            frame(lang, scene, title, sub, 1290, 2796, 0.82).save(
                os.path.join(apple_dir, name))
            frame(lang, scene, title, sub, 2064, 2752, 0.52).save(
                os.path.join(ipad_dir, name))
        print(lang, "10 screenshots x Play/iPhone/iPad")
    return 0


if __name__ == "__main__":
    sys.exit(main())
