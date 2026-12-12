import '../../core/services/ad_service.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/iap_config.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/exam_text.dart';
import '../../core/services/purchase_service.dart';
import '../../core/store/app_store.dart';
import '../../data/questions.dart';
import '../study/study_page.dart';
import '../../core/theme/app_theme.dart';

const _modIcons = <String, IconData>{
  'turkce': Icons.menu_book_rounded,
  'mat': Icons.calculate_rounded,
  'tarih': Icons.account_balance_rounded,
  'yurt': Icons.groups_rounded,
  'cog': Icons.public_rounded,
};
const _modColors = <String, Color>{
  'turkce': Color(0xFFD64550),
  'mat': Color(0xFF2F7DE1),
  'tarih': Color(0xFFB7791F),
  'yurt': Color(0xFF2E9E6B),
  'cog': Color(0xFF7A5AF8),
};

String modKey(String m) => 'mod${m[0].toUpperCase()}${m.substring(1)}';

class PracticePage extends ConsumerStatefulWidget {
  const PracticePage({super.key});

  @override
  ConsumerState<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends ConsumerState<PracticePage> {
  String _mod = 'all';
  int _answeredBack = 0;

  @override
  void dispose() {
    // Session end: the practice flow is closing after real engagement.
    // Interstitial only here (never mid-practice); capped inside AdService.
    if (_answeredBack >= 5) {
      AdService.maybeShowInterstitial();
    }
    super.dispose();
  }
  Map<String, int> _unlocks = const {};

  @override
  void initState() {
    super.initState();
    allSectionUnlocks().then((u) {
      if (mounted) setState(() => _unlocks = u);
    });
  }

  Future<void> _offerUnlockChoices(Question q) async {
    final t = context.t;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('unlockAdTitle')),
        content: Text(t('unlockAdBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('later'),
            child: Text(t('notNow')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('pro'),
            child: Text(t('seePro')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop('ad'),
            child: Text(t('watchAdUnlock')),
          ),
        ],
      ),
    );
    if (!mounted || choice == null || choice == 'later') return;
    if (choice == 'pro') {
      context.push('/paywall', extra: 'locked');
      return;
    }
    // Strictly opt-in rewarded ad; unlock only on the SDK reward callback.
    // No ad is shown once the day's bonus is gone or only the last paid
    // question is left: the user would watch an ad and get nothing.
    final size = questionModuleSizes[q.mod] ?? 0;
    final cap = size - IAPConfig.freeCountFor(size);
    final used = _unlocks[q.mod] ?? 0;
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

  /// Visible boundary between the free questions and the locked rest. The
  /// rewarded ad used to be reachable only by tapping a small lock icon on a
  /// locked question, which nobody discovers; this row states the split and
  /// offers both ways forward.
  Widget _freeLimitRow(BuildContext context, List<Question> list) {
    final t = context.t;
    final total = list.length;
    final free = freeLimitFor(_mod, _unlocks);
    final left = total - free;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_outline, size: 18, color: scheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t('freeLimitTitle'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              t('freeLimitRow', {
                'free': '$free',
                'total': '$total',
                'left': '$left',
              }),
              style: TextStyle(fontSize: 13, color: scheme.onSecondaryContainer),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => _offerUnlockChoices(list[free]),
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 20),
                  label: Text(t('watchAdUnlock')),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => context.push('/paywall', extra: 'locked'),
                  child: Text(t('seePro')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Rewarded video for a whole module, reachable from the subject card on
  /// the Practice tab so it does not need a scroll into the question list.
  Future<void> _watchAdForModule(String m) async {
    final size = questionModuleSizes[m] ?? 0;
    final cap = size - IAPConfig.freeCountFor(size);
    final used = _unlocks[m] ?? 0;
    if (await adGrantsLeft(m) <= 0 || adRoomFor(cap, used) <= 0) {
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
    if (earned) await grantSectionUnlocks(m);
    if (!mounted) return;
    if (!shown) {
      context.push('/paywall', extra: 'locked');
      return;
    }
    final u = await allSectionUnlocks();
    if (mounted) setState(() => _unlocks = u);
  }

  List<Widget> _overview(BuildContext context, int missedCount) {
    final t = context.t;
    final raw = ref.watch(prefsProvider).getString('ekStats');
    final Map<String, dynamic> st = raw == null
        ? {}
        : jsonDecode(raw) as Map<String, dynamic>;
    int solved(String m) => ((st[m] as List?)?[0] as num?)?.toInt() ?? 0;
    int right(String m) => ((st[m] as List?)?[1] as num?)?.toInt() ?? 0;
    final totalSolved = qMods.fold<int>(0, (a, m) => a + solved(m));
    final totalRight = qMods.fold<int>(0, (a, m) => a + right(m));
    final total = questions.length;
    final frac = total == 0 ? 0.0 : (totalSolved / total).clamp(0.0, 1.0);
    final acc = totalSolved == 0 ? 0 : (totalRight / totalSolved * 100).round();
    final tt = Theme.of(context).textTheme;
    final pro = PurchaseService.proUnlocked;
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.deep, AppColors.seed, Color(0xFF2B5CA8)],
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: frac,
                          strokeWidth: 9,
                          strokeCap: StrokeCap.round,
                          backgroundColor: Colors.white24,
                          color: AppColors.accent,
                        ),
                      ),
                      Text(
                        '${(frac * 100).round()}%',
                        style: tt.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '\u2066$totalSolved / $total\u2069',
                        style: tt.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t('correctPct', {'n': '$acc'}),
                        style: tt.bodyMedium?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.deep,
                ),
                onPressed: () async {
                  final i = totalSolved % total;
                  final locked = !pro && !isQuestionFreeWith(questions[i], _unlocks);
                  if (locked) {
                    context.push('/paywall', extra: 'locked');
                    return;
                  }
                  await context.push('/question/${questions[i].id}');
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 26),
                label: Text(
                  t('continueBtn'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      for (final m in qMods) ...[
        Builder(
          builder: (context) {
            final n = questions.where((q) => q.mod == m).length;
            final done = solved(m);
            final c = _modColors[m]!;
            return Card(
              child: InkWell(
                onTap: () => setState(() => _mod = m),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(_modIcons[m], color: c),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t(modKey(m)),
                              style: tt.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: n == 0 ? 0 : (done / n).clamp(0.0, 1.0),
                              minHeight: 6,
                              color: c,
                              backgroundColor: c.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            const SizedBox(height: 4),
                            Text('\u2066$done / $n\u2069', style: tt.bodySmall),
                            if (!pro) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.lock_outline_rounded,
                                      size: 14, color: tt.bodySmall?.color),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      t('freeLimitRow', {
                                        'free': '${freeLimitFor(m, _unlocks)}',
                                        'total': '$n',
                                        'left':
                                            '${n - freeLimitFor(m, _unlocks)}',
                                      }),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: tt.bodySmall?.color,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (n > freeLimitFor(m, _unlocks))
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      minimumSize: const Size(0, 34),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    onPressed: () => _watchAdForModule(m),
                                    icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                        size: 18),
                                    label: Text(
                                      t('watchAdUnlock'),
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
      ],
      Card(
        child: ListTile(
          leading: const Icon(Icons.replay_rounded),
          title: Text(t('missedChip', {'n': '$missedCount'})),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => setState(() => _mod = 'missed'),
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final pro = PurchaseService.proUnlocked;
    final missed =
        ref.watch(prefsProvider).getStringList('ekMissed') ?? const [];
    var list = questions.toList();
    if (_mod == 'missed') {
      list = list.where((q) => missed.contains(q.id)).toList();
    } else if (_mod != 'all') {
      list = list.where((q) => q.mod == _mod).toList();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          t('practiceTitle'),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        if (_mod == 'all') ..._overview(context, missed.length),
        Card(
          child: ListTile(
            leading: const Icon(Icons.event_note_outlined),
            title: Text(t('studyTitle')),
            subtitle: Text(t('studyReadiness')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const StudyPage())),
          ),
        ),
        const SizedBox(height: 4),
        if (_mod != 'all')
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(t('all')),
                    selected: _mod == 'all',
                    onSelected: (_) => setState(() => _mod = 'all'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(t('missedChip', {'n': '${missed.length}'})),
                    selected: _mod == 'missed',
                    onSelected: (_) => setState(() => _mod = 'missed'),
                  ),
                ),
                for (final m in qMods)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(t(modKey(m))),
                      selected: _mod == m,
                      onSelected: (_) => setState(() => _mod = m),
                    ),
                  ),
              ],
            ),
          ),
        if (!pro && qMods.contains(_mod)) ...[
          const SizedBox(height: 8),
          Text(
            t('freeBanner', {
              'n': '${IAPConfig.freeCountFor(list.length)}'
            }),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 12),
        if (_mod == 'missed' && list.isEmpty) Text(t('missedEmpty')),
        for (var i = 0; i < (_mod == 'all' ? 0 : list.length); i++)
          if (!pro &&
              _mod != 'all' &&
              _mod != 'missed' &&
              i == freeLimitFor(_mod, _unlocks) &&
              list.length > i)
            _freeLimitRow(context, list)
          else
          Builder(
            builder: (context) {
              final q = list[i];
              final locked = !pro && !isQuestionFreeWith(q, _unlocks);
              return Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: ExamText(
                    q.q(context.lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(t(modKey(q.mod))),
                  trailing: locked ? const Icon(Icons.lock_outline) : null,
                  onTap: () async {
                    if (locked) {
                      _offerUnlockChoices(q);
                      return;
                    }
                    await context.push('/question/${q.id}');
                    if (mounted) setState(() {});
                    _answeredBack++;
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
