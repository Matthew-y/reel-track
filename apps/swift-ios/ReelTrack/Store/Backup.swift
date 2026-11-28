import Foundation

/// 备份文件结构（我的 → 数据导入与导出）。
///
/// 只包含作品数据，不含外观 / 提醒等本机偏好——换设备后外观应该由新设备自己决定。
struct BackupFile: Codable, Sendable {
    var app: String
    var version: Int
    var exportedAt: Date
    var series: [Series]
    var movies: [Movie]

    static let currentVersion = 1

    init(series: [Series], movies: [Movie], exportedAt: Date = Date()) {
        self.app = "ReelTrack"
        self.version = Self.currentVersion
        self.exportedAt = exportedAt
        self.series = series
        self.movies = movies
    }
}

/// 导入结果：按作品名称合并，已存在的同名词条保持原样（不覆盖进度）。
struct ImportSummary: Equatable, Sendable {
    var addedSeries = 0
    var skippedSeries = 0
    var addedMovies = 0
    var skippedMovies = 0

    var addedCount: Int { addedSeries + addedMovies }
    var skippedCount: Int { skippedSeries + skippedMovies }
}

enum BackupError: LocalizedError, Equatable {
    /// 不是 ReelTrack 的备份文件，或版本过新
    case unrecognized
    /// 文件里一条数据都没有
    case empty

    var errorDescription: String? {
        switch self {
        case .unrecognized:
            return "这不是 ReelTrack 的备份文件，或文件版本过新。"
        case .empty:
            return "备份文件里没有作品数据。"
        }
    }
}
