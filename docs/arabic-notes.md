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

## What was changed, 20 December 2026

The 383 Arabic explanations were translated and merged (PR #59, main e89403e,
14 commits, one per batch). Only `expAr` moved: a programmatic diff against the
pre-change file shows `id`, `mod`, `qEn`, `qAr`, `choicesEn`, `choicesAr`,
`correct` and `expEn` identical for all 1,111 questions.

Two things to read before the next audit reports them as findings:

- **`expEn` is still Turkish in all 1,111 questions. This is a decision, not an
  oversight.** English is a real audience (the repo ships `store/listing_en.md`
  and `fastlane/.../en-US/`), but the question text is Turkish because that is
  what the exam is, so an English explanation of a Turkish sentence adds little
  today. Instead of writing 1,111 English explanations, the English surfaces
  now say what is true: the listing reads "Every question has a short
  explanation, in Turkish like the question text", Google Play's full
  description says the answers are explained in Turkish, and the English
  onboarding bullet reads "Every question explained (in Turkish)". If English
  demand shows up in the numbers, translate `expEn` then. Until then, do not
  open it as a new defect.
- **113 `expAr` values contain no Arabic characters, and that is correct.**
  Their Turkish original was bare arithmetic ("7² + 24² = 625 = 25².",
  "5! = 120."), which is the same sentence in every language. The honest
  detector rule for this bank is *no Arabic characters AND no Turkish
  characters* (ı ş ğ ç ö ü); under that rule the count is zero. A detector that
  flags "5! = 120." as a missing translation teaches people to ignore it.

## How much was looked at

2,223 pairs were extracted and compared against their English, out of 4,564
Arabic strings in this repo - about 49%. The pair set here is the Arabic
explanations, which is where the app's teaching copy lives. Nothing was changed
in this repo; the number is here so the counts above can be weighed.
