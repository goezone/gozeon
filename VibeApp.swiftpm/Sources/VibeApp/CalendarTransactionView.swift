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
            VStack(spacing: 20) {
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
                                let isSelected = selectedDate == value.date
                                let isToday = calendar.isDateInToday(value.date)
                                let weekday = calendar.component(.weekday, from: value.date)
                                
                                Button(action: {
                                    if isSelected {
                                        isShowingDailyDetail = true
                                    } else {
                                        selectedDate = value.date
                                    }
                                }) {
                                    VStack(spacing: 4) {
                                        Text("\(value.day)")
                                            .font(.subheadline.bold())
                                            .foregroundColor(
                                                isToday ? Theme.neonGreen : 
                                                (weekday == 1 ? .red : (weekday == 7 ? .blue : .white))
                                            )
                                        
                                        // Daily Finance & Events Summary
                                        let dailyIncome = transactions.filter { $0.type == .income && calendar.isDate($0.date, inSameDayAs: value.date) }.reduce(0) { $0 + $1.amount }
                                        let dailyExpense = transactions.filter { $0.type == .expense && calendar.isDate($0.date, inSameDayAs: value.date) }.reduce(0) { $0 + $1.amount }
                                        let hasEvents = !CalendarManager.shared.events(for: value.date).isEmpty
                                        
                                        VStack(spacing: 2) {
                                            if dailyIncome > 0 || dailyExpense > 0 {
                                                HStack(spacing: 2) {
                                                    if dailyIncome > 0 { Circle().fill(Color.blue).frame(width: 3, height: 3) }
                                                    if dailyExpense > 0 { Circle().fill(Color.red).frame(width: 3, height: 3) }
                                                }
                                            } else {
                                                Spacer().frame(height: 3)
                                            }
                                            
                                            if hasEvents {
                                                RoundedRectangle(cornerRadius: 1)
                                                    .fill(Color.gray.opacity(0.5))
                                                    .frame(width: 10, height: 2)
                                            } else {
                                                Spacer().frame(height: 2)
                                            }
                                            
                                            // Transaction Indicator (Neon Green Dot)
                                            if !transactions.filter({ calendar.isDate($0.date, inSameDayAs: value.date) }).isEmpty {
                                                Circle()
                                                    .fill(Theme.neonGreen)
                                                    .frame(width: 4, height: 4)
                                            } else {
                                                Spacer().frame(height: 4)
                                            }
                                        }
                                    }
                                    .frame(height: 64)
                                    .frame(maxWidth: .infinity)
                                    .background(isToday ? Theme.neonGreen.opacity(0.05) : Color.clear)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(isSelected ? Theme.neonGreen : Color.clear, lineWidth: 2)
                                    )
                                    .cornerRadius(8)
                                }
                        } else {
                            Text("")
                        }
                    }
                }
                .padding()
                .background(Theme.darkCard)
                .cornerRadius(16)
                .padding(.horizontal)
                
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
