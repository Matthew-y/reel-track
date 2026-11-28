import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_state.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ReelTrackApp(state: AppState(prefs)));
}

class ReelTrackApp extends StatelessWidget {
  const ReelTrackApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    // 只在主题模式变化时重建 MaterialApp，页面内部的重绘交给 AppScope
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: state.themeModeNotifier,
      builder: (context, mode, _) => AppScope(
        state: state,
        child: MaterialApp(
          title: 'ReelTrack',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(AppTokens.light),
          darkTheme: buildTheme(AppTokens.dark),
          themeMode: mode,
          home: const AppShell(),
        ),
      ),
    );
  }
}
