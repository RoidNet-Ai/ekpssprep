# Arabic notes - EKPSS Prep

Read this before changing any Arabic string in this app.

## The finding: missing translations, not wrong ones

Measured in lib/data/questions.dart on 20 December 2026 (1,112 questions):

- `expAr` (the Arabic explanation shown after answering): 1,111 entries, of
  which **383 contain no Arabic at all** - they are Turkish sentences shown to
  an Arabic reader. 333 of the Arabic ones also carry Turkish diacritics, which
  points at partial translation rather than a clean split.
- `expEn` (the English explanation): 1,111 entries, **all of them Turkish**.
  Not one is English.

Two of the 383, quoted so the fix can be recognised rather than re-measured:

1. `"Hiçbir" bitişik yazılır. "Her şey" ve "birkaç" için de doğru yazım
   sırasıyla ayrı ve bitişiktir.`
2. `"Evde" sözcüğündeki "-de" bulunma hâli ekidir ve bitişik yazılır.
   Diğerlerinde "de" bağlaçtır, ayrı yazılır.`

The question stems and the options are translated and correct in the sample
read, and the answer key is a positional index, so it cannot drift. What is
missing is the part that teaches why.

## Is English a real audience?

Yes. The repo ships `store/listing_en.md` and `fastlane/metadata/android/en-US/`.
The English listing already discloses that "Question text is in Turkish, as in
the exam. In the Arabic interface, many questions also have Arabic
translations" - but it also promises "Every question has a short explanation",
which is false in English today.

## Open items, and the ruling on them (20 December 2026)

- **383 Arabic explanations: translate them, all 383.** Arabic is the audience.
- **1,111 English explanations: do not translate them now.** Instead the English
  listing stops promising "every question has a short explanation" and says
  plainly that the explanation is in Turkish. If English demand shows up in the
  numbers, translate then. Shipping a true sentence beats a half-built feature.
- Nothing to do about the stems: Turkish questions are what the exam is.

Neither is an Arabic audit task; both are translation work and are tracked
separately. Nothing in this app was changed by the audit itself.

## How the audit was done

Stems, options and ~45 explanation pairs read by hand; the counts above are
exact, from the source file. The structural detector's flags here were all
ordinal-style false positives ("10. sınıf" rendered as "الصف العاشر", which is
correct Arabic practice).
