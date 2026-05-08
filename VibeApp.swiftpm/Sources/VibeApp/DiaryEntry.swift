import Foundation
import SwiftData

@Model
final class DiaryEntry {
    var id: String // yyyy-MM-dd format for unique daily diary
    var date: Date
    var content: String
    
    init(date: Date = Date(), content: String = "") {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        self.id = formatter.string(from: date)
        self.date = date
        self.content = content
    }
}
