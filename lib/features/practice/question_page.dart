import '../../core/widgets/native_ad_card.dart';
import 'dart:convert';

import 'package:go_router/go_router.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/services/ad_service.dart';
import '../../core/services/purchase_service.dart';
import '../../core/widgets/exam_text.dart';
import '../../core/tts/speak.dart';
import '../../data/missed.dart';
import '../../data/questions.dart';
import 'practice_page.dart' show modKey;


/// True while the store screenshots are being rendered.
///
/// This app's progress is written by a free function that talks to
/// SharedPreferences directly rather than by a store that owns it, so the gate
/// has to live here. That is itself the finding: progress with no single owner
/// can be written from anywhere, and nothing can assert what it should hold.
/// `!kReleaseMode` keeps the flag out of a release build.
const bool _captureMode =
    bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

Future<void> recordAnswer(String mod, bool ok, [String? id]) async {
  if (_captureMode) return;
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

  /// Today's rewarded-ad unlocks per module; null until loaded. The gate
  /// below consults this so a question opened by a rewarded video today
  /// stays open, while every other paid question stays locked even when
  /// RevenueCat never configured (only a real Pro entitlement opens all).
  Map<String, int>? _unlocks;

  @override
  void initState() {
    super.initState();
    allSectionUnlocks().then((u) {
      if (mounted) setState(() => _unlocks = u);
    });
  }

  /// Rewarded video from the locked screen: grants 10 more questions in
  /// this module for today, only on the SDK reward callback.
  Future<void> _offerAd(Question q) async {
    final size = questionModuleSizes[q.mod] ?? 0;
    final cap = size - IAPConfig.freeCountFor(size);
    final used = _unlocks?[q.mod] ?? 0;
    if (await adGrantsLeft(q.mod) <= 0 || adRoomFor(cap, used) <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t('adBonusUsed'))));
      }
      return;
    }
    var earned = false;
    final shown = await AdService.showRewarded(onEarned: () {
      earned = true;
    });
    if (earned) await grantSectionUnlocks(q.mod);
    if (!mounted) return;
    if (!shown) {
      context.push('/paywall', extra: 'locked');
      return;
    }
    final u = await allSectionUnlocks();
    if (mounted) setState(() => _unlocks = u);
  }

  /// Locked boundary screen: states the module split and offers both ways
  /// forward (rewarded video +10 today, or Pro). Reached from the list, the
  /// Continue button, a deep link, and the Next button after the last free
  /// question, so no route walks a free user through the paid bank.
  Widget _locked(BuildContext context, Question q) {
    final t = context.t;
    final total = questionModuleSizes[q.mod] ?? 0;
    final free = freeLimitFor(q.mod, _unlocks ?? const {});
    return Scaffold(
      appBar: AppBar(title: Text(t(modKey(q.mod)))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 12),
              Text(
                t('unlockAdTitle'),
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(t('unlockAdBody'), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                t('freeLimitRow', {
                  'free': '$free',
                  'total': '$total',
                  'left': '${total - free}',
                }),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _offerAd(q),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: Text(t('watchAdUnlock')),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.push('/paywall', extra: 'locked'),
                child: Text(t('seePro')),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(t('notNow')),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
    // Gate at the page itself, not only in the list: the Next button, the
    // Continue button and any deep link land here, and a paid question must
    // stay locked on every route. Free questions (and Pro) render at once;
    // a question beyond the free slice waits for today's ad unlocks, then
    // either opens (unlocked by a rewarded video) or shows the boundary.
    if (!PurchaseService.proUnlocked && !isQuestionFree(q)) {
      if (_unlocks == null) {
        return Scaffold(
          appBar: AppBar(title: Text(t(modKey(q.mod)))),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      if (!isQuestionFreeWith(q, _unlocks!)) return _locked(context, q);
    }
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
                    ? Icon(Icons.check_circle, semanticLabel: t('correct'))
                    : i == _picked
                    ? Icon(Icons.cancel, semanticLabel: t('wrong'))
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
