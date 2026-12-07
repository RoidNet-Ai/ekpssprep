import sys,os; sys.path.insert(0,'/tmp/frames')
from lib import *
R='/tmp/work/ekpssprep'
pal=dict(bg1=(8,22,44),bg2=(32,70,128),accent=(255,201,51),fg=(255,255,255),fg2=(214,226,246))
B=f'{R}/assets/fonts/almarai/Almarai-ExtraBold.ttf'; Rg=f'{R}/assets/fonts/almarai/Almarai-Regular.ttf'
S=f'{R}/test/goldens'
LB='/tmp/fonts/Roboto-Bold.ttf'; LR='/tmp/fonts/Roboto-Regular.ttf'
files=['answered','question','glossary','examfacts','stats','settings','contrast','library']
caps={
'tr-TR':[('Cevabı gör, nedenini öğren','Her sorunun altında kısa açıklama'),('Sade ve okunaklı sorular','Büyük yazı, net seçenekler'),('Bilgi kartları','Konu özetleri elinin altında'),('Sınav bilgileri','ÖSYM kılavuzuna dayalı bilgiler'),('İlerlemeni takip et','Ders ders doğru oranın'),('Yazı boyutu ve tema','Rahat okuma için ayarlar'),('Yüksek kontrast tema','Zor görenler için net ekran'),('Konu konu çalış','Devam et, ilerlemeni gör')],
'en-US':[('See the answer, learn why','A short explanation under each question'),('Clear, readable questions','Large text, simple options'),('Study cards','Topic summaries at hand'),('Exam facts','Based on the official ÖSYM guide'),('Track your progress','Your accuracy, subject by subject'),('Text size and theme','Settings for comfortable reading'),('High-contrast theme','A sharper screen for low vision'),('Study subject by subject','Continue and see your progress')],
'ar':[('اعرف الإجابة وافهم السبب','شرح مختصر تحت كل سؤال'),('أسئلة واضحة ومقروءة','خط كبير وخيارات بسيطة'),('بطاقات المراجعة','ملخصات المواضيع بين يديك'),('معلومات الامتحان','مبنية على دليل ÖSYM الرسمي'),('تابع تقدمك','نسبة صوابك مادة بمادة'),('حجم الخط والمظهر','إعدادات لقراءة مريحة'),('مظهر عالي التباين','شاشة أوضح لضعاف البصر'),('ادرس مادة بمادة','تابع وشاهد تقدمك')]}
ft={'tr-TR':('EKPSS Hazırlık','Okunaklı sorular, açıklamalar ve deneme'),'en-US':('EKPSS Prep','Readable questions, explanations and mocks'),'ar':('تحضير EKPSS','أسئلة واضحة وشرح واختبارات')}
order=[7,0,1,2,3,4,5,6]
files=[files[i] for i in order]
for k in caps: caps[k]=[caps[k][i] for i in order]
for loc,raw in (('tr-TR','tr'),('en-US','en'),('ar','ar')):
    rtl=loc=='ar'; od=f'{R}/fastlane/metadata/android/{loc}/images'; os.makedirs(od+'/phoneScreenshots',exist_ok=True)
    for i,(f,(t,s)) in enumerate(zip(files,caps[loc]),1):
        frame(f'{S}/{raw}_{f}.png',t,s,f'{od}/phoneScreenshots/{i:02d}.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None,crop_top=0)
    feature(f'{R}/assets/icon/icon.png',ft[loc][0],ft[loc][1],[f'{S}/{raw}_library.png',f'{S}/{raw}_answered.png'],f'{od}/featureGraphic.png',pal,B if rtl else LB,Rg if rtl else LR,rtl=rtl,lang='ar' if rtl else None)
