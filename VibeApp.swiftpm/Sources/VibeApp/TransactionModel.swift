import Foundation
import SwiftData
import SwiftUI

enum TransactionType: String, Codable, CaseIterable {
    case income = "수익"
    case expense = "지출"
    case assetAddition = "자산 추가"
}

@Model
final class TransactionRecord {
    var id: UUID
    var amount: Double
    var type: TransactionType
    var category: String
    var note: String
    var date: Date
    var assetMethod: String // 현금, 특정 은행/카드 등
    
    init(amount: Double,
         type: TransactionType,
         category: String,
         note: String,
         date: Date = Date(),
         assetMethod: String) {
        self.id = UUID()
        self.amount = amount
        self.type = type
        self.category = category
        self.note = note
        self.date = date
        self.assetMethod = assetMethod
    }
}

// SwiftData Store Extension
extension RoutineStore {
    // RoutineStore를 AppStore 개념으로 확장하여 Transaction도 같은 컨테이너에서 관리
}

@Model
final class AssetItem {
    var id: UUID
    var name: String
    var principal: Double
    var currentValue: Double
    var category: String
    
    init(name: String, principal: Double, currentValue: Double, category: String) {
        self.id = UUID()
        self.name = name
        self.principal = principal
        self.currentValue = currentValue
        self.category = category
    }
}
