import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/theme/theme.dart';
import 'package:reeltrack_flutter/theme/tokens.dart';
import 'package:reeltrack_flutter/ui/shell.dart';

/// 约束：内容必须让出状态栏与 home indicator
/// （iPhone 16e: 顶部 47，iPhone 16 Pro: 59，底部 34）
void main() {
  setUpAll(() async {
    final text = File('/System/Library/Fonts/Supplemental/Arial Unicode.ttf');
    if (text.existsSync()) {
      final bytes = await text.readAsBytes();
      await (FontLoader('GoldenCJK')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  Future<Widget> buildApp() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    return AppScope(
      state: state,
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(AppTokens.light, fontFamily: 'GoldenCJK'),
          darkTheme: buildTheme(AppTokens.dark, fontFamily: 'GoldenCJK'),
          themeMode: state.themeMode,
          home: const AppShell(),
        ),
      ),
    );
  }

  testWidgets('顶栏不被状态栏遮挡，Tab bar 不被 home indicator 遮挡', (tester) async {
    const top = 59.0;
    const bottom = 34.0;
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: top, bottom: bottom);
    tester.view.viewPadding = const FakeViewPadding(top: top, bottom: bottom);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(await buildApp());
    await tester.pumpAndSettle();

    final titleRect = tester.getRect(find.text('我的影视'));
    expect(titleRect.top, greaterThanOrEqualTo(top), reason: '标题压到状态栏了');

    final iconRect = tester.getRect(find.byIcon(LucideIcons.plus).first);
    expect(iconRect.top, greaterThanOrEqualTo(top), reason: '顶栏图标压到状态栏了');

    // Tab bar 的文字必须在 home indicator 之上
    final tabRect = tester.getRect(find.text('首页'));
    expect(tabRect.bottom, lessThanOrEqualTo(852 - bottom), reason: 'Tab bar 被 home indicator 压住');
  });
}
