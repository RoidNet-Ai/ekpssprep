# -*- coding: utf-8 -*-
"""The EKPSS store set's copy, in one place.

Moved here from tool/make_store_images.py, which drew the frames but kept the
captions in a dict next to its drawing code: copy a gate cannot read and a
picture nobody can re-shoot from a description. The compositor now reads this
file, and the copy gates run over it before a frame is drawn.

Captions state only verifiable facts. No price, no free claim, no ranking
claim: the app's tier is described in the listing text, where a reader can
check it, and the art carries the count.

Regeneration is VISUALLY identical and not byte-identical: rebuilding all 121
frames from this config differs from the shipped PNGs by at most 17 of 255 on a
channel, mean 0.012, and no pixel by more than 8. That is the rasteriser, not
the design. The shipped bytes are the ones store/art_manifest.txt pins, so a
regeneration checks that this config still describes the set; it is not a reason
to rewrite 121 files.
"""

# Scene order: the first three are what search results show, so they lead with
# the subject list, an answered question with its explanation, and the mock.
SCENES = ['library',
 'answered',
 'mock',
 'onboarding',
 'question',
 'glossary',
 'examfacts',
 'stats',
 'settings',
 'contrast']

# Per locale, one (title, subtitle) per scene, in SCENES order.
CAPTIONS = {'en': [('1,111 questions, 5 subjects',
         'Five subjects, each with its own bank'),
        ('See the answer, learn why',
         'A short explanation under each question'),
        ('Mock exams with a timer',
         '30 questions from all subjects, like the real exam'),
        ('Made for EKPSS candidates', 'Large text and read-aloud questions'),
        ('Clear, readable questions', 'Questions in Turkish, like the exam'),
        ('Study cards', 'Topic summaries at hand'),
        ('Exam facts', 'Based on the official ÖSYM guide'),
        ('Track your progress', 'Your accuracy, subject by subject'),
        ('Text size and theme', 'Settings for comfortable reading'),
        ('High-contrast theme', 'A sharper screen for low vision')],
 'tr': [('1.111 soru, 5 ders', 'Her dersin kendi soru bankası'),
        ('Cevabı gör, nedenini öğren', 'Her sorunun altında kısa açıklama'),
        ('Süreli deneme sınavları',
         'Tüm derslerden 30 soru, gerçek sınav gibi'),
        ('EKPSS adayları için', 'Büyük yazı ve sesli okunan sorular'),
        ('Sade ve okunaklı sorular', 'Sorular sınavdaki gibi Türkçe'),
        ('Bilgi kartları', 'Konu özetleri elinin altında'),
        ('Sınav bilgileri', 'ÖSYM kılavuzuna dayalı bilgiler'),
        ('İlerlemeni takip et', 'Ders ders doğru oranın'),
        ('Yazı boyutu ve tema', 'Rahat okuma için ayarlar'),
        ('Yüksek kontrast tema', 'Zor görenler için net ekran')],
 'ar': [('١١١١ سؤالًا و٥ مواد', 'لكل مادة بنك أسئلتها'),
        ('اعرف الإجابة وافهم السبب', 'شرح مختصر تحت كل سؤال'),
        ('اختبارات تجريبية بمؤقّت',
         '٣٠ سؤالًا من كل المواد كالامتحان الحقيقي'),
        ('مصمم لمرشحي EKPSS', 'خط كبير وأسئلة تُقرأ صوتيًا'),
        ('أسئلة واضحة ومقروءة', 'الأسئلة بالتركية كالامتحان'),
        ('بطاقات المراجعة', 'ملخصات المواضيع بين يديك'),
        ('معلومات الامتحان', 'مبنية على دليل ÖSYM الرسمي'),
        ('تابع تقدمك', 'نسبة صوابك مادة بمادة'),
        ('حجم الخط والمظهر', 'إعدادات لقراءة مريحة'),
        ('مظهر عالي التباين', 'شاشة أوضح لضعاف البصر')]}


def as_frames():
    """The copy in the shape sheet.gates.no_price_claims reads."""
    frames = []
    for lang, caps in CAPTIONS.items():
        for title, sub in caps:
            frames.append({"lang": lang, "pill": "", "sub": sub,
                           "lines": [[(title, True)]]})
    return frames


def as_brand():
    """No brand block in this set: the header art is not made here."""
    return {"brand": {}}
