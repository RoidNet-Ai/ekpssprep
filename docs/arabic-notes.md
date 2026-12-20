# Arabic notes - EKPSS Prep

Read this before adding or changing an Arabic string in this app.

## What a pass on 20 December 2026 established

The bank, structurally, over 100% of it: 1,111 questions, each with qAr, an Arabic
choice per Turkish choice, an Arabic explanation and a correct index.

- 0 empty Arabic stems, 0 choice-count mismatches, 0 empty Arabic explanations.
- 113 of the 1,111 Arabic explanations contain no Arabic at all - they are
  arithmetic and algebra derivations ("7² + 24² = 625 = 25².", "5! = 120."). That
  is not a gap: a derivation is the same sentence in every language, and writing
  it out in Arabic would add nothing. Recorded here because a scan that counts
  "explanations without Arabic" will report 113 and someone will chase them.
- The three language maps (tr/en/ar) have 176 keys each, at parity, no key on one
  side only.

## One thing that is a defect in the English, not the Arabic

`ob2Title` reads "Every question explained (in Turkish)" in English and
"كل سؤال مع الشرح" in Arabic - the Arabic drops the parenthesis. That looks like a
dropped detail until you notice the bank now carries `expAr`, an Arabic
explanation for every question: the Arabic is right and the English claim is out
of date. The Arabic was left alone; the English needs the parenthesis removed, and
that is not an Arabic change.

## What was NOT done

The 176 UI strings were not all read: about 40 were read against the English
before this run ended. Nothing in those 40 was wrong. The other 136, and the
1,111 Arabic explanations themselves, were not read - the structural pass says
nothing was dropped or empty, and says nothing about whether a sentence is a good
translation.

## Gates

Not run: no string was changed in this pass, so there was nothing to gate. The
structural checks above were run as Python over the Dart source.
