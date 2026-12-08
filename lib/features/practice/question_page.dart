import '../../core/widgets/native_ad_card.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../core/widgets/exam_text.dart';
import '../../core/tts/speak.dart';
import '../../data/missed.dart';
import '../../data/questions.dart';
import 'practice_page.dart' show modKey;

Future<void> recordAnswer(String mod, bool ok, [String? id]) async {
  final prefs = await SharedPreferences.getInstance();
  if (id != null) {
    await prefs.setStringList(
      'ekMissed',
      updateMissed(prefs.getStringList('ekMissed') ?? const [], id, ok),
    );
  }
  final raw = prefs.getString('ekStats');
  final Map<String, dynamic> m = raw == null
      ? {}
      : jsonDecode(raw) as Map<String, dynamic>;
  final cur = (m[mod] as List?) ?? [0, 0];
  m[mod] = [
    (cur[0] as num).toInt() + 1,
    (cur[1] as num).toInt() + (ok ? 1 : 0),
  ];
  await prefs.setString('ekStats', jsonEncode(m));
}

class QuestionPage extends StatefulWidget {
  const QuestionPage({super.key, required this.questionId});

  final String questionId;

  @override
  State<QuestionPage> createState() => _QuestionPageState();
}

class _QuestionPageState extends State<QuestionPage> {
  int? _picked;
  bool _recorded = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = context.lang;
    final idx = questions.indexWhere((x) => x.id == widget.questionId);
    if (idx < 0) {
      // Unknown/stale id (bank changed, bad deep link): never crash to the
      // release grey screen.
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(t('questionNotFound'))),
      );
    }
    final q = questions[idx];
    final answered = _picked != null;
    final order = shuffledOrder(q);
    final choiceList = q.choices(lang);

    return Scaffold(
      appBar: AppBar(
        title: Text(t(modKey(q.mod))),
        actions: [
          SpeakButton(
            text:
                '${q.q(lang)}. ${[for (var i = 0; i < 4; i++) '${String.fromCharCode(65 + i)}: ${choiceList[order[i]]}'].join('. ')}',
            language: 'tr-TR',
            size: 30,
            label: t('readAloud'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t('questionOf', {'a': '${idx + 1}', 'b': '${questions.length}'}),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          ExamText(
            q.q(lang),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          ),
          Text(
            t('questionsNote'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < 4; i++)
            Card(
              color: !answered
                  ? null
                  : order[i] == q.correct
                  ? Colors.green.shade100
                  : i == _picked
                  ? Colors.red.shade100
                  : null,
              // The answered states use a fixed pale background, so the ink
              // must be dark in BOTH themes (was unreadable in dark mode).
              child: ListTile(
                textColor: (!answered || (order[i] != q.correct && i != _picked))
                    ? null
                    : const Color(0xFF1B1B1B),
                iconColor: (!answered || (order[i] != q.correct && i != _picked))
                    ? null
                    : const Color(0xFF1B1B1B),
                leading: CircleAvatar(child: Text(String.fromCharCode(65 + i))),
                title: ExamText(
                  choiceList[order[i]],
                  style: TextStyle(
                    fontSize: 18,
                    color: !answered ||
                            (order[i] != q.correct && i != _picked)
                        ? null
                        : const Color(0xFF1B1B1B),
                  ),
                ),
                trailing: !answered
                    ? null
                    : order[i] == q.correct
                    ? const Icon(Icons.check_circle, semanticLabel: 'Doğru')
                    : i == _picked
                    ? const Icon(Icons.cancel, semanticLabel: 'Yanlış')
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                minTileHeight: 64,
                onTap: answered
                    ? null
                    : () {
                        setState(() => _picked = i);
                        if (!_recorded) {
                          _recorded = true;
                          recordAnswer(q.mod, order[i] == q.correct, q.id);
                        }
                      },
              ),
            ),
          const NativeAdCard(),
          if (answered) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order[_picked!] == q.correct
                            ? t('correct')
                            : t('wrong'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: order[_picked!] == q.correct
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ExamText('${t('explanation')}: ${q.exp(lang)}'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (idx + 1 < questions.length)
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) =>
                        QuestionPage(questionId: questions[idx + 1].id),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward),
                label: Text(t('next')),
              ),
          ],
        ],
      ),
    );
  }
}
