import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reeltrack_flutter/data/app_state.dart';
import 'package:reeltrack_flutter/theme/theme.dart';
import 'package:reeltrack_flutter/theme/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:reeltrack_flutter/ui/shell.dart';
import 'package:reeltrack_flutter/ui/widgets.dart';

void main() {
  setUpAll(() async {
    final text = File('/System/Library/Fonts/Supplemental/Arial Unicode.ttf');
    if (text.existsSync()) {
      final bytes = await text.readAsBytes();
      await (FontLoader('GoldenCJK')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
    }
  });

  Future<(AppState, Widget)> setup() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final state = AppState(prefs, now: () => DateTime(2026, 11, 26, 12));
    final app = AppScope(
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
    return (state, app);
  }

  Future<void> pumpAt(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
  }

  testWidgets('切换 Tab 与分段', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    await tester.tap(find.byIcon(LucideIcons.tv));
    await tester.pumpAndSettle();
    expect(find.text('正在观看'), findsWidgets);

    await tester.tap(find.text('美剧').last);
    await tester.pumpAndSettle();
    expect(state.kind.name, 'tv');

    await tester.tap(find.widgetWithText(AppChip, '已完结'));
    await tester.pumpAndSettle();
    expect(state.filter.name, 'finished');

    await tester.tap(find.byIcon(LucideIcons.film));
    await tester.pumpAndSettle();
    expect(find.text('待看'), findsWidgets);
  });

  testWidgets('进入详情并推进进度', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    await tester.tap(find.text('葬送的芙莉莲').first);
    await tester.pumpAndSettle();
    expect(find.text('观看进度'), findsOneWidget);
    expect(find.text('更新信息'), findsOneWidget);

    final before = state.seriesById('frieren')!.current;
    state.bump(1);
    await tester.pumpAndSettle();
    expect(state.seriesById('frieren')!.current, before + 1);

    state.back();
    await tester.pumpAndSettle();
    expect(find.text('我的影视'), findsOneWidget);
  });

  testWidgets('添加作品：校验 → 保存 → 进入详情', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openForm();
    await tester.pumpAndSettle();
    expect(find.text('添加作品'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, '测试新番');
    await tester.pumpAndSettle();
    expect(state.canSave, isTrue);

    state.save();
    await tester.pumpAndSettle();
    expect(state.view, AppView.detail);
    expect(state.series.first.title, '测试新番');
    expect(find.text('测试新番'), findsWidgets);
  });

  testWidgets('搜索：过滤与空结果', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openSearch();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '芙莉莲');
    await tester.pumpAndSettle();
    expect(find.text('葬送的芙莉莲'), findsWidgets);
    expect(find.text('动漫'), findsWidgets);

    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('没有找到'), findsOneWidget);
  });

  testWidgets('更新时间：改星期 + 完成写回草稿', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openForm();
    await tester.pumpAndSettle();
    state.openTime();
    await tester.pumpAndSettle();
    expect(find.text('每周更新日'), findsOneWidget);

    state.setTimeDraft(weekday: 3, hour: 21, minute: 30);
    state.confirmTime();
    await tester.pumpAndSettle();

    expect(state.view, AppView.form);
    expect(state.draft!.weekday, 3);
    expect(state.draft!.time, '21:30');
  });

  testWidgets('数据导入与导出入口', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    await tester.tap(find.byIcon(LucideIcons.user));
    await tester.pumpAndSettle();
    await tester.tap(find.text('数据导入与导出'));
    await tester.pumpAndSettle();

    expect(find.text('导出备份'), findsOneWidget);
    expect(find.text('导入备份'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('导出备份'), findsNothing);
    expect(state.view, AppView.profile);
  });

  testWidgets('页面切换会播放过渡动画', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);
    expect(find.text('我的影视'), findsOneWidget);

    state.openSeries('frieren');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));

    // 过渡中：新页面已进入，旧页面还在退场
    expect(find.text('观看进度'), findsOneWidget);
    expect(find.text('我的影视'), findsOneWidget, reason: '旧页面应在滑动退场');

    await tester.pumpAndSettle();
    expect(find.text('我的影视'), findsNothing, reason: '过渡结束后旧页面应移除');
  });

  testWidgets('系统返回：详情回列表、表单回上一级', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openSeries('frieren');
    await tester.pumpAndSettle();
    expect(state.view, AppView.detail);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(state.view, AppView.home, reason: '详情页的系统返回应回到列表，而不是退出 App');
    expect(state.detailId, isNull);

    state.openForm();
    await tester.pumpAndSettle();
    expect(state.view, AppView.form);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(state.view, AppView.home, reason: '表单的系统返回应回到上一级');
    expect(state.draft, isNull);

    // 根级 Tab 允许退出：PopScope 不应拦截
    final popScope = tester.widgetList(find.byWidgetPredicate((w) => w is PopScope)).first as PopScope;
    expect(popScope.canPop, isTrue);
  });

  testWidgets('系统返回：更新时间只退回表单并保留草稿', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openForm();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '草稿作品');
    await tester.pumpAndSettle();
    state.openTime();
    await tester.pumpAndSettle();
    expect(state.view, AppView.time);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(state.view, AppView.form, reason: '时间页返回应回到表单');
    expect(state.draft!.title, '草稿作品', reason: '返回不应丢掉已填内容');
  });

  testWidgets('系统返回：搜索回原页面', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openSearch();
    await tester.pumpAndSettle();
    expect(state.view, AppView.search);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(state.view, AppView.home);
    expect(state.query, isEmpty);
  });

  testWidgets('删除时需要二次确认', (tester) async {
    final (state, app) = await setup();
    await pumpAt(tester, app);

    state.openSeries('frieren');
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(find.textContaining('删除《葬送的芙莉莲》'), findsOneWidget);
    expect(find.text('取消'), findsWidgets);

    await tester.tap(find.text('删除').last);
    await tester.pumpAndSettle();
    expect(state.seriesById('frieren'), isNull);
  });
}
