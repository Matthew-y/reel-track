import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_state.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(prefs)..startClock();
  runApp(ReelTrackApp(state: state));
}

class ReelTrackApp extends StatefulWidget {
  const ReelTrackApp({super.key, required this.state});

  final AppState state;

  @override
  State<ReelTrackApp> createState() => _ReelTrackAppState();
}

class _ReelTrackAppState extends State<ReelTrackApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// 从后台回来时重新校准「今天」，跨过零点的情况也能纠正
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.state.refreshClock();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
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
