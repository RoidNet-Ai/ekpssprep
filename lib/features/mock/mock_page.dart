import 'dart:async';

import 'package:clock/clock.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../core/widgets/exam_text.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/progress_store.dart';
import '../../data/questions.dart';
import '../study/study_data.dart';

class MockPage extends ConsumerStatefulWidget {
  const MockPage({super.key});

  @override
  ConsumerState<MockPage> createState() => _MockPageState();
}

class _MockPageState extends ConsumerState<MockPage> {
  List<Question>? _qs;
  int _i = 0;
  int _score = 0;
  int? _picked;
  bool _done = false;
  int _best = -1;
  int _extra = 0; // 0 none, 1 = +1/3, 2 = +2/3
  int _left = 0;
  int _deadlineMs = 0;
  MockSnapshot? _saved;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      setState(() => _best = p.getInt('ekMockBest') ?? -1);
    });
    loadMockSnapshot().then((s) {
      if (mounted) setState(() => _saved = s);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _remaining() =>
      ((_deadlineMs - clock.now().millisecondsSinceEpoch) / 1000).ceil();

  Future<void> _persist(int index) => saveMockSnapshot(
    MockSnapshot(
      ids: [for (final q in _qs!) q.id],
      index: index,
      score: _score,
      deadlineMs: _deadlineMs,
      extra: _extra,
    ),
  );

  void _runTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _done) return;
      setState(() => _left = _remaining());
      if (_left <= 0) _finish();
    });
  }

  void _start() {
    final base = 30 * 60;
    final secs = base + base * _extra ~/ 3;
    _deadlineMs = clock.now().millisecondsSinceEpoch + secs * 1000;
    _left = secs;
    final shuffled = questions.toList()..shuffle();
    setState(() {
      _qs = shuffled.take(30).toList();
      _i = 0;
      _score = 0;
      _picked = null;
      _done = false;
      _saved = null;
    });
    _persist(0);
    _runTimer();
  }

  void _resume() {
    final snap = _saved;
    if (snap == null) return;
    final byId = {for (final q in questions) q.id: q};
    final qs = [for (final id in snap.ids) byId[id]!];
    _extra = snap.extra;
    _deadlineMs = snap.deadlineMs;
    _score = snap.score;
    _left = _remaining();
    setState(() {
      _qs = qs;
      _i = snap.index.clamp(0, qs.length - 1);
      _picked = null;
      _done = false;
      _saved = null;
    });
    if (snap.index >= qs.length || _left <= 0) {
      _finish();
    } else {
      _runTimer();
    }
  }

  Future<void> _finish() async {
    _timer?.cancel();
    if (_done) return;
    await clearMockSnapshot();
    final prefs = await SharedPreferences.getInstance();
    if (_score > _best) {
      _best = _score;
      await prefs.setInt('ekMockBest', _score);
    }
    setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final lang = context.lang;
    final pro = PurchaseService.proUnlocked;

    if (!pro) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 12),
              Text(t('mockLocked'), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.push('/paywall', extra: 'mock'),
                child: Text(t('pro')),
              ),
            ],
          ),
        ),
      );
    }

    if (_qs == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t('mockTitle'),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              if (_saved != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text(
                          t('mockResumeTitle'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(t('mockResumeBody'), textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton(
                              key: const Key('mock_resume'),
                              onPressed: _resume,
                              child: Text(t('mockResume')),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                await clearMockSnapshot();
                                if (mounted) setState(() => _saved = null);
                              },
                              child: Text(t('mockDiscard')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(t('mockDesc'), textAlign: TextAlign.center),
              if (_best >= 0) ...[
                const SizedBox(height: 8),
                Text(
                  t('bestScore', {'n': '$_best', 'of': '30'}),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                t('extraTime'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final e in [
                    (0, 'extraNone'),
                    (1, 'extraThird'),
                    (2, 'extraTwoThirds'),
                  ])
                    ChoiceChip(
                      label: Text(t(e.$2)),
                      selected: _extra == e.$1,
                      onSelected: (_) => setState(() => _extra = e.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow),
                label: Text(t('mockStart')),
              ),
            ],
          ),
        ),
      );
    }

    if (_done) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t('yourScore'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_left <= 0) Text(t('timeUp')),
              Text(
                '$_score / 30',
                style: Theme.of(context).textTheme.displayMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.replay),
                label: Text(t('restart')),
              ),
            ],
          ),
        ),
      );
    }

    final q = _qs![_i];
    final answered = _picked != null;
    final order = shuffledOrder(q);
    final choiceList = q.choices(lang);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LinearProgressIndicator(value: (_i + 1) / _qs!.length),
        const SizedBox(height: 8),
        Semantics(
          label: t('timeLeft', {
            'm': '${_left ~/ 60}',
            's': (_left % 60).toString().padLeft(2, '0'),
          }),
          excludeSemantics: true,
          child: Text(
            t('timeLeft', {
              'm': '${_left ~/ 60}',
              's': (_left % 60).toString().padLeft(2, '0'),
            }),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t('questionOf', {'a': '${_i + 1}', 'b': '30'}),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        ExamText(
          q.q(lang),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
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
                  color: !answered || (order[i] != q.correct && i != _picked)
                      ? null
                      : const Color(0xFF1B1B1B),
                ),
              ),
              trailing: !answered
                  ? null
                  : order[i] == q.correct
                  ? Icon(Icons.check_circle, semanticLabel: t('correct'))
                  : i == _picked
                  ? Icon(Icons.cancel, semanticLabel: t('wrong'))
                  : null,
              minTileHeight: 64,
              onTap: answered
                  ? null
                  : () {
                      setState(() => _picked = i);
                      if (order[i] == q.correct) _score++;
                      ref
                          .read(progressProvider)
                          .recordAnswer(
                            q.mod,
                            order[i] == q.correct,
                            id: q.id,
                          );
                      _persist(_i + 1);
                    },
            ),
          ),
        if (answered) ...[
          const SizedBox(height: 12),
          ExamText('${t('explanation')}: ${q.exp(lang)}'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (_i + 1 >= _qs!.length) {
                _finish();
              } else {
                setState(() {
                  _i++;
                  _picked = null;
                });
              }
            },
            child: Text(_i + 1 >= _qs!.length ? t('finish') : t('next')),
          ),
        ],
      ],
    );
  }
}
