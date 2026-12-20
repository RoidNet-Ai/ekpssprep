import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../data/questions.dart';
import '../practice/practice_page.dart' show modKey;

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  Map<String, dynamic> _stats = {};
  int _best = -1;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('ekStats');
    setState(() {
      _stats = raw == null ? {} : jsonDecode(raw) as Map<String, dynamic>;
      _best = prefs.getInt('ekMockBest') ?? -1;
      _loaded = true;
    });
  }

  Future<void> _reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ekStats');
    await prefs.remove('ekMockBest');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final total = _stats.values.fold<int>(
      0,
      (a, b) => a + ((b as List)[0] as num).toInt(),
    );
    final right = _stats.values.fold<int>(
      0,
      (a, b) => a + ((b as List)[1] as num).toInt(),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          t('statsTitle'),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.quiz_outlined),
            title: Text(total == 0
                ? t('answeredNone')
                : t('answered', {'n': '$total'})),
            subtitle: Text(
              total == 0
                  ? t('statsEmpty')
                  : t('correctPct', {'n': '${(100 * right / total).round()}'}),
            ),
          ),
        ),
        if (_best >= 0)
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(t('bestScore', {'n': '$_best', 'of': '30'})),
            ),
          ),
        const SizedBox(height: 12),
        for (final m in qMods)
          if (_stats[m] != null)
            Builder(
              builder: (context) {
                final a = (_stats[m] as List)[0] as num;
                final c = (_stats[m] as List)[1] as num;
                final pct = a == 0 ? 0 : (100 * c / a).round();
                return Card(
                  child: ListTile(
                    title: Text(t(modKey(m))),
                    subtitle: LinearProgressIndicator(
                      value: a == 0 ? 0 : c / a,
                    ),
                    trailing: Text('$pct%'),
                  ),
                );
              },
            ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _reset,
          icon: const Icon(Icons.delete_outline),
          label: Text(t('resetStats')),
        ),
      ],
    );
  }
}
