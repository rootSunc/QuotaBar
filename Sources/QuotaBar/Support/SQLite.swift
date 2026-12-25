import Foundation
import SQLite3

/// 只读其他工具的数据库
enum SQLite {
    /// 每行第一列的内容；nil 表示文件或表不存在、无法读取
    static func values(_ path: String, _ query: String) -> [Data]? {
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        var database: OpaquePointer?, statement: OpaquePointer?
        defer { sqlite3_finalize(statement); sqlite3_close(database) }
        guard sqlite3_open_v2(path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return nil }
        sqlite3_busy_timeout(database, 250)
        guard sqlite3_prepare_v2(database, query, -1, &statement, nil) == SQLITE_OK else { return nil }
        var rows: [Data] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                if let bytes = sqlite3_column_blob(statement, 0) { rows.append(Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, 0)))) }
            case SQLITE_DONE: return rows
            default: return nil
            }
        }
    }
}
