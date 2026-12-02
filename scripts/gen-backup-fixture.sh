#!/usr/bin/env bash
# 用 iOS 版真实的 makeBackupData() 导出 shared/fixtures/backup-v1.json。
#
# 为什么要有这个脚本：跨端互读测试依赖一份「Swift 真实产出」的备份文件，
# 手写 JSON 只能证明字段名对得上，证明不了实现一致。
# 数据种子变了以后重跑一次，Android / iOS 侧测试都会读取这份文件。
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/apps/swift-ios"
OUT="$ROOT/shared/fixtures/backup-v1.json"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# AppStore 引用了 Design/Navigation.swift 里的导航类型，而它依赖 SwiftUI，
# 命令行编译不了；这里只补命令行用得到的最小桩。
cat > "$TMP/stubs.swift" <<'SW'
import Foundation

enum RTTab: Int, CaseIterable, Hashable, Identifiable, Sendable {
    case home, series, movie, profile
    var id: Int { rawValue }
}

enum Route: Hashable {
    case series(String)
    case movie(String)
}
SW

cat > "$TMP/main.swift" <<'SW'
import Foundation

@main
struct FixtureExporter {
    static func main() {
        MainActor.assumeIsolated {
            let suite = "reeltrack.fixture.\(UUID().uuidString)"
            let defaults = UserDefaults(suiteName: suite)!
            defaults.removePersistentDomain(forName: suite)

            let store = AppStore(defaults: defaults)
            do {
                let data = try store.makeBackupData()
                let path = CommandLine.arguments[1]
                try data.write(to: URL(fileURLWithPath: path))
                print("导出完成：\(store.series.count) 部剧集 / \(store.movies.count) 部电影 → \(path)")
            } catch {
                print("导出失败：\(error)")
                exit(1)
            }
        }
    }
}
SW

swiftc -swift-version 5 -parse-as-library -o "$TMP/export" \
  "$APP/ReelTrack/Models/Models.swift" \
  "$APP/ReelTrack/Models/SeedData.swift" \
  "$APP/ReelTrack/Store/Backup.swift" \
  "$APP/ReelTrack/Store/AppStore.swift" \
  "$TMP/stubs.swift" "$TMP/main.swift" \
  -Xfrontend -disable-sandbox

mkdir -p "$(dirname "$OUT")"
"$TMP/export" "$OUT"