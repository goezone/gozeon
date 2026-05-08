import Foundation
import SwiftData
import SwiftUI

@Model
final class RoutineRecord {
    var id: String // yyyy-MM-dd format for unique daily record
    var date: Date
    var completedRoutines: [String]
    var emotions: [String] // Store EmotionVibe raw values
    
    init(date: Date = Date(), completedRoutines: [String] = [], emotions: [String] = []) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        self.id = formatter.string(from: date)
        self.date = date
        self.completedRoutines = completedRoutines
        self.emotions = emotions
    }
}

// SwiftData Store Setup for AppGroup (if needed for Widget)
@MainActor
class RoutineStore {
    static let shared = RoutineStore()
    
    let container: ModelContainer
    
    init() {
        do {
            // 위젯 확장을 위한 AppGroup 공유 컨테이너 URL 설정 가능
            // let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.goseongju.VibeApp")!.appendingPathComponent("Routine.sqlite")
            // let schema = Schema([RoutineRecord.self])
            // let config = ModelConfiguration(schema: schema, url: url)
            // container = try ModelContainer(for: schema, configurations: [config])
            
            let schema = Schema([RoutineRecord.self, TransactionRecord.self, TaskItem.self, DiaryEntry.self, AssetItem.self])
            let config = ModelConfiguration(schema: schema)
            
            do {
                container = try ModelContainer(for: schema, configurations: [config])
            } catch {
                print("ModelContainer 초기화 실패 (스키마 변경됨): \(error)")
                // 개발 환경에서 스키마가 변경되었을 때 기존 데이터를 삭제하고 다시 생성합니다.
                let url = config.url
                try? FileManager.default.removeItem(at: url)
                try? FileManager.default.removeItem(at: url.deletingPathExtension().appendingPathExtension("sqlite-shm"))
                try? FileManager.default.removeItem(at: url.deletingPathExtension().appendingPathExtension("sqlite-wal"))
                
                // 삭제 후 다시 시도
                container = try ModelContainer(for: schema, configurations: [config])
            }
        } catch {
            fatalError("Failed to initialize ModelContainer: \(error)")
        }
    }
}
