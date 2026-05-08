import SwiftUI
import SwiftData

struct RoutineGridView: View {
    let days = 7
    let routines: [String]
    let records: [RoutineRecord]
    
    @Environment(\.modelContext) private var modelContext
    
    private var weekDates: [Date] {
        var calendar = Calendar.current
        calendar.firstWeekday = 1 // 일요일 시작
        let today = Date()
        guard let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: today)) else {
            return []
        }
        return (0..<7).compactMap { dayOffset in
            calendar.date(byAdding: .day, value: dayOffset, to: startOfWeek)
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
        VStack(alignment: .leading, spacing: 20) {
            // 주간 루틴기록 요약
            VStack(alignment: .leading, spacing: 8) {
                Text("주간 루틴기록 (Weekly Routine)")
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack(spacing: 10) {
                    ForEach(weekDates, id: \.self) { date in
                        let dateString = formatDateString(date)
                        let record = records.first(where: { $0.id == dateString })
                        let rate = routines.isEmpty ? 0 : Double(record?.completedRoutines.count ?? 0) / Double(routines.count)
                        let emotions = record?.emotions.compactMap { EmotionVibe(rawValue: $0) } ?? []
                        
                        VStack(spacing: 4) {
                            VibeCell(selectedEmotions: emotions, achievementRate: rate)
                                .frame(width: 32, height: 32)
                            
                            Text(formatDay(date))
                                .font(.system(size: 8))
                                .foregroundColor(Calendar.current.isDateInToday(date) ? Theme.neonGreen : .gray)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            
            Divider().background(Color.gray.opacity(0.3))
            
            Text("Routine Grass")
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
                    
                    // 그리드 열 (이번 주)
                    HStack(spacing: 8) {
                        ForEach(weekDates, id: \.self) { date in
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
                                    let dateString = formatDateString(date)
                                    let record = records.first(where: { $0.id == dateString })
                                    let completed = record?.completedRoutines.contains(routine) ?? false
                                    
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.white.opacity(0.001))
                                            .frame(width: 28, height: 28)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 6)
                                                    .stroke(Color.white.opacity(0.05), lineWidth: 1)
                                            )
                                        
                                        if completed {
                                            // 완료된 경우: 깔끔한 단색 네온 그린
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(Theme.neonGreen)
                                                .frame(width: 20, height: 20)
                                        } else {
                                            RoundedRectangle(cornerRadius: 4)
                                                .fill(Theme.darkCard)
                                                .frame(width: 20, height: 20)
                                        }
                                    }
                                    .onTapGesture {
                                        toggleRoutine(routine, on: date)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    private func toggleRoutine(_ routine: String, on date: Date) {
        let dateString = formatDateString(date)
        if let record = records.first(where: { $0.id == dateString }) {
            if record.completedRoutines.contains(routine) {
                record.completedRoutines.removeAll { $0 == routine }
            } else {
                record.completedRoutines.append(routine)
            }
        } else {
            let newRecord = RoutineRecord(date: date, completedRoutines: [routine], emotions: [])
            modelContext.insert(newRecord)
        }
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
