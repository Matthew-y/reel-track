import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/theme/theme.dart';
import 'package:reeltrack_flutter/theme/tokens.dart';
import 'package:reeltrack_flutter/ui/shell.dart';
import 'support/paths.dart';

/// 视觉回归：用真实字体渲染 6 个场景，输出到 test/goldens/*.png
/// 运行：flutter test --update-goldens test/golden_test.dart
void main() {
  setUpAll(() async {
    // 测试环境默认字体没有中文字形，加载系统字体避免方块
    final file = File('/System/Library/Fonts/Supplemental/Arial Unicode.ttf');
    if (file.existsSync()) {
      final bytes = await file.readAsBytes();
      final loader = FontLoader('GoldenCJK')..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    }
    // 图标字体（Lucide）也一起加载，否则截图里全是方块
    final icons = appFile('test/fixtures/lucide.ttf');
    if (icons.existsSync()) {
      final bytes = await icons.readAsBytes();
      final loader = FontLoader('packages/lucide_icons_flutter/Lucide')
        ..addFont(Future.value(ByteData.view(bytes.buffer)));
      await loader.load();
    }
  });

  Future<AppState> makeState({bool dark = false}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    if (dark) {
      state.setFollowSystem(false);
      state.setDark(true);
    }
    return state;
  }

  Widget app(AppState state) => AppScope(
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

  Future<void> pumpAt(WidgetTester tester, Widget widget) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
  }

  testWidgets('golden · 首页', (tester) async {
    await pumpAt(tester, app(await makeState()));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/01-home.png'));
  });

  testWidgets('golden · 追剧', (tester) async {
    final state = await makeState();
    await pumpAt(tester, app(state));
    await tester.tap(find.text('追剧'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/02-series.png'));
  });

  testWidgets('golden · 电影', (tester) async {
    final state = await makeState();
    await pumpAt(tester, app(state));
    await tester.tap(find.text('电影'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/03-movies.png'));
  });

  testWidgets('golden · 剧集详情', (tester) async {
    final state = await makeState();
    await pumpAt(tester, app(state));
    state.openSeries('frieren');
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/04-detail.png'));
  });

  testWidgets('golden · 添加作品', (tester) async {
    final state = await makeState();
    await pumpAt(tester, app(state));
    state.openForm();
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/05-form.png'));
  });

  testWidgets('golden · 我的', (tester) async {
    final state = await makeState();
    await pumpAt(tester, app(state));
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/06-profile.png'));
  });

  testWidgets('golden · 平板宽度（820）', (tester) async {
    final state = await makeState();
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(state));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/08-tablet.png'));
  });

  testWidgets('golden · 状态栏安全区（59 / 34）', (tester) async {
    final state = await makeState();
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(state));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/09-safe-area.png'));
  });

  testWidgets('golden · 追剧（深色 + 安全区）', (tester) async {
    final state = await makeState(dark: true);
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(state));
    state.switchTab(AppView.series);
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/10-series-dark-safe.png'));
  });

  testWidgets('golden · 首页（深色）', (tester) async {
    await pumpAt(tester, app(await makeState(dark: true)));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/07-home-dark.png'));
  });

  test('数据层：完成状态会清空更新排期', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    state.openSeries('frieren');
    state.markCompleted('frieren');
    final s = state.seriesById('frieren')!;
    expect(s.watch.name, 'completed');
    expect(s.release.name, 'finished');
    expect(s.weekday, isNull);
    expect(s.current, s.total);
  });
}
