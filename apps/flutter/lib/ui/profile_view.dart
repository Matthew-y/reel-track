import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/app_state.dart';
import '../data/backup.dart';
import '../theme/tokens.dart';
import '../ui/shell.dart';
import '../ui/widgets.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = context.t;
    final isDark = state.effectiveDark(context);

    return AppPage(
      topBar: const AppTopBar(title: '我的'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('观看统计'),
          AppCard(
            child: AppList(
              children: [
                AppRow(tight: true, title: '动漫已看完', titleSize: 15, value: '${state.animeCompleted}'),
                AppRow(tight: true, title: '美剧已看完', titleSize: 15, value: '${state.tvCompleted}'),
                AppRow(tight: true, title: '电影已看', titleSize: 15, value: '${state.movieSeen}'),
                AppRow(tight: true, title: '正在追', titleSize: 15, value: '${state.watching.length}'),
                AppRow(tight: true, title: '待看', titleSize: 15, value: '${state.plannedCount}'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const SectionHeader('外观'),
          AppCard(
            child: AppList(
              children: [
                AppRow(
                  title: '跟随系统',
                  titleSize: 15,
                  subtitle: '随系统明暗自动切换',
                  trailing: AppSwitch(value: state.followSystem, onChanged: state.setFollowSystem),
                ),
                AppRow(
                  title: '深色外观',
                  titleSize: 15,
                  subtitle: state.followSystem ? '由系统决定' : '手动切换',
                  trailing: AppSwitch(
                    value: isDark,
                    enabled: !state.followSystem,
                    onChanged: state.setDark,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          const SectionHeader('设置'),
          AppCard(
            child: AppList(
              children: [
                AppRow(
                  title: '更新提醒',
                  titleSize: 15,
                  leading: Icon(LucideIcons.bell, size: 18, color: t.mutedFg),
                  trailing: AppSwitch(value: state.reminder, onChanged: state.setReminder),
                ),
                AppRow(
                  title: '数据导入与导出',
                  titleSize: 15,
                  leading: Icon(LucideIcons.database, size: 18, color: t.mutedFg),
                  trailing: Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                  onTap: () => _transfer(context, state),
                ),
                AppRow(
                  title: '关于 ReelTrack',
                  titleSize: 15,
                  leading: Icon(LucideIcons.info, size: 18, color: t.mutedFg),
                  trailing: Icon(LucideIcons.chevronRight, size: 16, color: t.mutedFg),
                  onTap: () => state.showToast('ReelTrack 1.0 · Flutter 构建'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ── 数据导入与导出 ────────────────────────────────────
  Future<void> _transfer(BuildContext context, AppState state) async {
    await showAppSheet(context, (sheetContext) {
      final sheetTokens = sheetContext.t;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '数据导入与导出',
              textAlign: TextAlign.center,
              style: AppType.btnSm.copyWith(color: sheetTokens.mutedFg, fontSize: 13),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: sheetTokens.border),
              borderRadius: Radiuses.r3,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SheetActionRow('导出备份', icon: LucideIcons.database, onTap: () async {
                  Navigator.pop(sheetContext);
                  await _export(context, state);
                }),
                Divider(height: 1, thickness: 1, color: sheetTokens.border),
                SheetActionRow('导入备份', icon: LucideIcons.inbox, onTap: () async {
                  Navigator.pop(sheetContext);
                  await _import(context, state);
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AppButton('取消', variant: BtnVariant.outline, block: true, onTap: () => Navigator.pop(sheetContext)),
        ],
      );
    });
  }

  Future<void> _export(BuildContext context, AppState state) async {
    final json = state.exportBackup();
    final date = DateTime.now().toIso8601String().split('T').first;
    try {
      final uri = await FilePicker.saveFile(
        dialogTitle: '导出备份',
        fileName: 'ReelTrack-Backup-$date.json',
        mimeType: 'application/json',
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
      if (uri != null && context.mounted) {
        state.showToast('已导出备份');
      }
    } catch (error) {
      if (context.mounted) {
        await showAppMessage(context, title: '导出失败', message: '$error');
      }
    }
  }

  Future<void> _import(BuildContext context, AppState state) async {
    try {
      final file = await FilePicker.pickFile(dialogTitle: '导入备份');
      if (file == null) return;
      final raw = await file.xFile.readAsString();
      final summary = state.importBackup(raw);
      if (context.mounted) {
        await showAppMessage(context, title: '导入完成', message: summary.message);
      }
    } on BackupException catch (error) {
      if (context.mounted) {
        await showAppMessage(context, title: '导入失败', message: error.message);
      }
    } catch (error) {
      if (context.mounted) {
        await showAppMessage(context, title: '导入失败', message: '文件读取失败：$error');
      }
    }
  }
}
