import 'dart:io';

/// 向上查找仓库根（以 `shared/fixtures` 为标志）。
///
/// `flutter test` 既可能在 `apps/flutter` 下跑，也可能在 monorepo 根跑，
/// 所以测试里不要用 CWD 相对路径直接拼，统一走这里。
Directory repoRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 6; i++) {
    if (Directory('${dir.path}/shared/fixtures').existsSync()) return dir;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  throw StateError('找不到仓库根（缺 shared/fixtures），当前目录：${Directory.current.path}');
}

/// 仓库共享的测试输入，例如 `sharedFixture('backup-v1.json')`
File sharedFixture(String name) => File('${repoRoot().path}/shared/fixtures/$name');

/// 本 App 目录下的文件，例如 `appFile('test/fixtures/lucide.ttf')`
File appFile(String relativePath) => File('${repoRoot().path}/apps/flutter/$relativePath');
