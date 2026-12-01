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

String modKey(String m) => 'mod${m[0].toUpperCase()}${m.substring(1)}';

class PracticePage extends ConsumerStatefulWidget {
  const PracticePage({super.key});

  @override
  ConsumerState<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends ConsumerState<PracticePage> {
  String _mod = 'all';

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
        if (!pro) ...[
          const SizedBox(height: 8),
          Text(
            t('freeBanner', {'n': '${IAPConfig.freeItemCount}'}),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 12),
        if (_mod == 'missed' && list.isEmpty) Text(t('missedEmpty')),
        for (var i = 0; i < list.length; i++)
          Builder(
            builder: (context) {
              final q = list[i];
              final idx = questions.indexOf(q);
              final locked = !pro && idx >= IAPConfig.freeItemCount;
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
                      context.push('/paywall');
                      return;
                    }
                    await context.push('/question/${q.id}');
                    if (mounted) setState(() {});
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
