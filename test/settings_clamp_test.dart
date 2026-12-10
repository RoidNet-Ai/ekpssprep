import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ekpssprep/core/store/app_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a stored setting outside the control list is replaced by the default',
      () async {
    SharedPreferences.setMockInitialValues({
      'langCode': 'de',
      'themeCode': 'neon',
      'textScale': 2.5,
    });
    final prefs = await SharedPreferences.getInstance();
    final container =
        ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    final state = container.read(appProvider);
    expect(state.langCode, 'system');
    expect(state.themeCode, 'system');
    expect(state.textScale, 1.0);

    // The bad values are written back so they cannot return on the next start.
    expect(prefs.getString('langCode'), 'system');
    expect(prefs.getString('themeCode'), 'system');
    expect(prefs.getDouble('textScale'), 1.0);
  });

  test('a stored setting the controls offer is kept as it is', () async {
    SharedPreferences.setMockInitialValues({
      'langCode': 'ar',
      'themeCode': 'contrast',
      'textScale': 1.3,
    });
    final prefs = await SharedPreferences.getInstance();
    final container =
        ProviderContainer(overrides: [prefsProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);

    final state = container.read(appProvider);
    expect(state.langCode, 'ar');
    expect(state.themeCode, 'contrast');
    expect(state.textScale, 1.3);
  });
}
