import SwiftUI
import SwiftData
import EventKit

struct CalendarTransactionView: View {
    let transactions: [TransactionRecord]
    
    @Query private var routineRecords: [RoutineRecord]
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @AppStorage("completedWeeklyGoals") private var completedGoalsData: Data = Data()
    
    @StateObject private var calendarManager = CalendarManager.shared
    
    @State private var currentMonth: Date = Date()
    @State private var selectedDate: Date? = nil
    @State private var isShowingDailyDetail = false
    
    private let calendar = Calendar.current
    
    private var totalRoutinesCount: Int {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData), !decoded.isEmpty {
            return decoded.count
        }
        return 5 // Default count
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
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
    
    private var monthlyIncome: Double {
        transactions.filter {
            $0.type == .income && calendar.isDate($0.date, equalTo: currentMonth, toGranularity: .month)
        }.reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyExpense: Double {
        transactions.filter {
            $0.type == .expense && calendar.isDate($0.date, equalTo: currentMonth, toGranularity: .month)
        }.reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyTotal: Double {
        monthlyIncome - monthlyExpense
    }
    
    private var completedGoalsForMonth: [CompletedGoal] {
        guard let decoded = try? JSONDecoder().decode([CompletedGoal].self, from: completedGoalsData) else { return [] }
        return decoded.filter { calendar.isDate($0.date, equalTo: currentMonth, toGranularity: .month) }.sorted(by: { $0.date > $1.date })
    }
    
    var body: some View {
        ScrollView {
            VStack {
            // Month Navigation
            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundColor(Theme.neonGreen)
                        .frame(width: 44, height: 44)
                }
                
                Spacer()
                
                Text(currentMonth.formatted(.dateTime.year().month(.wide)))
                    .font(.title2.bold())
                    .foregroundColor(Theme.neonGreen)
                
                Spacer()
                
                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                        .foregroundColor(Theme.neonGreen)
                        .frame(width: 44, height: 44)
                }
            }
            .padding(.horizontal)
            
            // Monthly Summary
            HStack {
                VStack {
                    Text("수입")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(monthlyIncome, specifier: "%.0f")")
                        .font(.subheadline.bold())
                        .foregroundColor(.blue)
                }
                Spacer()
                VStack {
                    Text("지출")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(monthlyExpense, specifier: "%.0f")")
                        .font(.subheadline.bold())
                        .foregroundColor(.red)
                }
                Spacer()
                VStack {
                    Text("합계")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(monthlyTotal, specifier: "%.0f")")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
            
            Divider().background(Color.gray.opacity(0.3))
            
            let daysOfWeek = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                ForEach(extractDates()) { value in
                    if value.day != -1 {
                        Button(action: {
                            selectedDate = value.date
                            isShowingDailyDetail = true
                        }) {
                            VStack(spacing: 4) {
                                Text("\(value.day)")
                                    .font(.subheadline)
                                    .foregroundColor(calendar.isDateInToday(value.date) ? Theme.neonGreen : .white)
                                    .fontWeight(calendar.isDateInToday(value.date) ? .bold : .regular)
                                
                                // Checklist Completion Dot
                                let completionRate = calculateCompletionRate(for: value.date)
                                if completionRate > 0 {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Theme.neonGreen.opacity(completionRate))
                                        .frame(width: 16, height: 6)
                                } else {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color.clear)
                                        .frame(width: 16, height: 6)
                                }
                                
                                // Events Indicator (Small pill)
                                let events = calendarManager.events(for: value.date)
                                if !events.isEmpty {
                                    Text(events.first?.title ?? "")
                                        .font(.system(size: 6))
                                        .lineLimit(1)
                                        .padding(.horizontal, 2)
                                        .background(Color(uiColor: UIColor(cgColor: events.first?.calendar.cgColor ?? UIColor.gray.cgColor)))
                                        .foregroundColor(.white)
                                        .cornerRadius(2)
                                        .frame(height: 10)
                                } else {
                                    Spacer().frame(height: 10)
                                }
                            }
                            .frame(height: 50)
                        }
                    } else {
                        Text("")
                    }
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(16)
            .padding()
            
            // 달성한 목표 히스토리
            if !completedGoalsForMonth.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("달성한 1주일 목표")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    ForEach(completedGoalsForMonth) { goal in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(goal.title)
                                    .font(.subheadline.bold())
                                    .foregroundColor(Theme.neonGreen)
                                Text("달성일: \(goal.date.formatted(.dateTime.year().month().day()))")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            Spacer()
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(Theme.neonGreen)
                        }
                        .padding()
                        .background(Color(white: 0.15))
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
            }
            
            Spacer(minLength: 40)
        }
        }
        .onAppear {
            calendarManager.requestAccess()
        }
        .sheet(isPresented: $isShowingDailyDetail) {
            if let date = selectedDate {
                DailyDetailView(date: date, transactions: transactions)
                    .presentationDetents([.large])
            }
        }
    }
    
    private func calculateCompletionRate(for date: Date) -> Double {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        guard let record = routineRecords.first(where: { $0.id == dateString }) else {
            return 0.0
        }
        
        let completed = Double(record.completedRoutines.count)
        let total = Double(totalRoutinesCount)
        
        guard total > 0 else { return 0.0 }
        return min(1.0, completed / total)
    }
}



struct DateValue: Identifiable {
    var id = UUID().uuidString
    var day: Int
    var date: Date
}

struct CalendarDateWrapper: Identifiable {
    let id = UUID()
    let date: Date
}
