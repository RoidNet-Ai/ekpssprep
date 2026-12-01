import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/widgets/exam_text.dart';
import '../../core/tts/speak.dart';
import '../../data/questions.dart';

/// Study cards: exam format notes and key facts per subject (Turkish).
class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = context.lang;
    final q = _query.trim().toLowerCase();
    final list = glossary
        .where(
          (g) =>
              q.isEmpty ||
              g.termEn.toLowerCase().contains(q) ||
              g.defEn.toLowerCase().contains(q),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          t('glossaryTitle'),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(t('questionsNote'), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Card(
          child: ExpansionTile(
            leading: const Icon(Icons.info_outline),
            title: Text(
              t('examFacts'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final i in [1, 2, 3, 4, 5]) ...[
                Text(
                  t('ef${i}t'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(t('ef$i')),
                const SizedBox(height: 4),
                Text(
                  t('ef${i}s'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: t('searchGlossary'),
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        for (final g in list)
          Card(
            child: ExpansionTile(
              title: ExamText(
                g.term(lang),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ExamText(
                      g.def(lang),
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SpeakButton(
                    text: '${g.term(lang)}. ${g.def(lang)}',
                    language: 'tr-TR',
                    size: 30,
                    label: t('readAloud'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
