import SwiftUI
import SwiftData
import EventKit

struct BehaviorCalendarView: View {
    @Query private var records: [RoutineRecord]
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @StateObject private var calendarManager = CalendarManager.shared
    
    @State private var currentMonth: Date = Date()
    private let calendar = Calendar.current
    
    private var totalRoutinesCount: Int {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData), !decoded.isEmpty {
            return decoded.count
        }
        return 5
    }
    
    private func extractDates() -> [DateValue] {
        var days: [DateValue] = []
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!
        let weekday = calendar.component(.weekday, from: startOfMonth)
        
        for _ in 0..<(weekday - 1) {
            days.append(DateValue(day: -1, date: startOfMonth))
        }
        
        let range = calendar.range(of: .day, in: .month, for: startOfMonth)!
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(DateValue(day: day, date: date))
            }
        }
        return days
    }
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("일정 및 달성 기록")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                HStack(spacing: 20) {
                    Button(action: { changeMonth(by: -1) }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(Theme.neonGreen)
                    }
                    Text(currentMonth.formatted(.dateTime.year().month()))
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                    Button(action: { changeMonth(by: 1) }) {
                        Image(systemName: "chevron.right")
                            .foregroundColor(Theme.neonGreen)
                    }
                }
            }
            .padding(.horizontal)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 10) {
                ForEach(extractDates()) { value in
                    if value.day != -1 {
                        VStack(spacing: 4) {
                            Text("\(value.day)")
                                .font(.caption2)
                                .foregroundColor(calendar.isDateInToday(value.date) ? Theme.neonGreen : .white)
                            
                            // Routine Completion Dot
                            let rate = calculateCompletionRate(for: value.date)
                            if rate > 0 {
                                Circle()
                                    .fill(Theme.neonGreen.opacity(rate))
                                    .frame(width: 6, height: 6)
                            } else {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 6, height: 6)
                            }
                            
                            // Event Dots
                            let events = calendarManager.events(for: value.date)
                            if !events.isEmpty {
                                HStack(spacing: 2) {
                                    ForEach(0..<min(events.count, 3), id: \.self) { _ in
                                        Circle()
                                            .fill(Color.blue)
                                            .frame(width: 3, height: 3)
                                    }
                                }
                            } else {
                                Spacer().frame(height: 3)
                            }
                        }
                        .frame(height: 35)
                    } else {
                        Spacer().frame(height: 35)
                    }
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(16)
        }
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }
    
    private func calculateCompletionRate(for date: Date) -> Double {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        guard let record = records.first(where: { $0.id == dateString }) else { return 0 }
        return Double(record.completedRoutines.count) / Double(totalRoutinesCount)
    }
}
