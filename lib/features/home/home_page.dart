import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/widgets/banner_ad_widget.dart';
import '../practice/practice_page.dart';
import '../mock/mock_page.dart';
import '../glossary/glossary_page.dart';
import '../stats/stats_page.dart';
import '../settings/settings_page.dart';
import '../../widgets/back_scope.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final pages = [
      PracticePage(),
      MockPage(),
      GlossaryPage(),
      StatsPage(),
      SettingsPage(),
    ];
    return BackScope(
      message: t('pressBackAgain'),
      onBack: () {
        if (_tab == 0) return false;
        setState(() => _tab = 0);
        return true;
      },
      child: Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: pages[_tab]),
            // Adaptive banner, hidden until one loads and never for Pro users.
            const BannerAdBox(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.quiz_outlined),
            label: t('navPractice'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.timer_outlined),
            label: t('navMock'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            label: t('navGlossary'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            label: t('navStats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: t('navSettings'),
          ),
        ],
      ),
    ),
    );
  }
}
