import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/strings.dart';
import '../../core/services/reminder_service.dart';
import '../practice/practice_page.dart' show modKey;
import 'study_data.dart';

/// Readiness estimate, exam date, daily goal and an opt-in daily reminder.
class StudyPage extends StatefulWidget {
  const StudyPage({super.key});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  Readiness _r = const Readiness(0, {});
  DateTime? _exam;
  int _goal = 20;
  bool _rem = false;
  int _remMin = 20 * 60;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final r = loadReadiness(p);
    final d = p.getString('ekExamDate');
    if (!mounted) return;
    setState(() {
      _r = r;
      _exam = d == null ? null : DateTime.tryParse(d);
      _goal = p.getInt('ekGoal') ?? 20;
      _rem = p.getBool('ekRemOn') ?? false;
      _remMin = p.getInt('ekRemMin') ?? 20 * 60;
      _loaded = true;
    });
  }

  int? get _days {
    final e = _exam;
    if (e == null) return null;
    final now = clock.now();
    return DateTime(
      e.year,
      e.month,
      e.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  Future<void> _pickDate() async {
    final now = clock.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _exam ?? now.add(const Duration(days: 60)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d == null) return;
    final p = await SharedPreferences.getInstance();
    await p.setString('ekExamDate', d.toIso8601String());
    if (!mounted) return;
    setState(() => _exam = d);
  }

  Future<void> _setGoal(int g) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('ekGoal', g);
    setState(() => _goal = g);
    if (_rem) await _schedule();
  }

  Future<bool> _schedule() => ReminderService.instance.schedule(
    hour: _remMin ~/ 60,
    minute: _remMin % 60,
    title: context.t('appName'),
    body: context.t('studyReminderBody', {'n': '$_goal'}),
    channelName: context.t('studyReminderChannel'),
  );

  Future<void> _toggleReminder(bool on) async {
    final t = context.t;
    final messenger = ScaffoldMessenger.of(context);
    final p = await SharedPreferences.getInstance();
    if (!on) {
      await ReminderService.instance.cancel();
      await p.setBool('ekRemOn', false);
      if (mounted) setState(() => _rem = false);
      return;
    }
    final ok = await ReminderService.instance.requestPermission();
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(t('studyReminderDenied'))));
      return;
    }
    final set = await _schedule();
    await p.setBool('ekRemOn', set);
    if (mounted) setState(() => _rem = set);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _remMin ~/ 60, minute: _remMin % 60),
    );
    if (t == null) return;
    final p = await SharedPreferences.getInstance();
    _remMin = t.hour * 60 + t.minute;
    await p.setInt('ekRemMin', _remMin);
    if (_rem) await _schedule();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final days = _days;
    final sug = suggestedGoal(days ?? 0);
    final hh = (_remMin ~/ 60).toString().padLeft(2, '0');
    final mm = (_remMin % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text(t('studyTitle'))),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('studyReadiness'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_r.percent}%',
                          key: const Key('readiness_percent'),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        for (final e in _r.byMod.entries)
                          Text('${t(modKey(e.key))}: ${e.value}%'),
                        const SizedBox(height: 6),
                        Text(
                          t('studyReadinessNote'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: ListTile(
                    title: Text(t('studyExamDate')),
                    subtitle: Text(
                      _exam == null
                          ? t('studyExamDateNone')
                          : t('studyDaysLeft', {'n': '${days ?? 0}'}),
                    ),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: _pickDate,
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t('studyGoal'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(t('studyGoalSuggest', {'n': '$sug'})),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final g in {10, 20, 30, 50, sug})
                              ChoiceChip(
                                label: Text('$g'),
                                selected: _goal == g,
                                onSelected: (_) => _setGoal(g),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const Key('reminder_switch'),
                        title: Text(t('studyReminder')),
                        subtitle: Text(t('studyReminderHint')),
                        value: _rem,
                        onChanged: _toggleReminder,
                      ),
                      if (_rem)
                        ListTile(
                          title: Text(t('studyReminderTime')),
                          trailing: Text('$hh:$mm'),
                          onTap: _pickTime,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t('studyTranslationNote'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}
