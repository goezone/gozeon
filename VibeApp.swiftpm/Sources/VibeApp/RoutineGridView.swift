import SwiftUI
import SwiftData

struct RoutineGridView: View {
    let days = 7
    let routines: [String]
    let records: [RoutineRecord]
    
    private var pastDates: [Date] {
        (0..<days).reversed().compactMap { dayOffset in
            Calendar.current.date(byAdding: .day, value: -dayOffset, to: Date())
        }
    }
    
    private func isCompleted(routine: String, date: Date) -> Bool {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        guard let record = records.first(where: { $0.id == dateString }) else {
            return false
        }
        return record.completedRoutines.contains(routine)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }
    
    private func formatDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "E"
        return formatter.string(from: date)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Daily Grass")
                .font(.headline)
                .foregroundColor(.white)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    // 루틴 이름 열
                    VStack(alignment: .trailing, spacing: 12) {
                        // 날짜 공간 (M/d, 요일)
                        VStack(spacing: 2) {
                            Text(" ")
                                .font(.caption2)
                            Text(" ")
                                .font(.caption2)
                        }
                        .frame(height: 30)
                        
                        ForEach(routines, id: \.self) { routine in
                            Text(routine)
                                .font(.caption)
                                .foregroundColor(.gray)
                                .frame(height: 20)
                        }
                    }
                    
                    // 그리드 열 (과거 7일)
                    HStack(spacing: 8) {
                        ForEach(pastDates, id: \.self) { date in
                            VStack(spacing: 12) {
                                // 날짜 및 요일
                                VStack(spacing: 2) {
                                    Text(formatDate(date))
                                        .font(.caption2)
                                        .foregroundColor(Calendar.current.isDateInToday(date) ? Theme.neonGreen : .gray)
                                    Text(formatDay(date))
                                        .font(.caption2)
                                        .foregroundColor(Calendar.current.isDateInToday(date) ? Theme.neonGreen : .gray)
                                }
                                .frame(height: 30)
                                
                                ForEach(routines, id: \.self) { routine in
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(isCompleted(routine: routine, date: date) ? Theme.neonGreen : Theme.darkCard)
                                        .frame(width: 20, height: 20)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(white: 0.1)) // Dark Card fallback or Theme.darkCard
        .cornerRadius(16)
    }
}
