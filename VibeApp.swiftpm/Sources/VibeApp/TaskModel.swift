import Foundation
import SwiftData

enum TaskUrgency: String, Codable {
    case urgent = "긴급"
    case notUrgent = "여유"
}

enum TaskImportance: String, Codable {
    case important = "중요"
    case notImportant = "보통"
}

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var urgency: TaskUrgency
    var importance: TaskImportance
    var createdAt: Date
    var dueDate: Date?
    
    init(title: String, urgency: TaskUrgency, importance: TaskImportance, dueDate: Date? = nil) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.urgency = urgency
        self.importance = importance
        self.createdAt = Date()
        self.dueDate = dueDate
    }
}
