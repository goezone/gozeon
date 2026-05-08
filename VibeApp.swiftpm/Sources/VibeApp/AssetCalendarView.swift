import SwiftUI
import SwiftData

struct AssetCalendarView: View {
    let transactions: [TransactionRecord]
    
    @State private var currentMonth: Date = Date()
    @State private var selectedDate: Date? = nil
    @State private var isShowingFinancialDetail = false
    
    private let calendar = Calendar.current
    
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
    
    // 누적 자산 계산 로직: 해당 월 말일까지의 모든 자산 추가 내역 합산
    private var cumulativeAssets: Double {
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!)!
        return transactions.filter { $0.type == .assetAddition && $0.date <= endOfMonth }.reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyIncome: Double {
        transactions.filter { $0.type == .income && calendar.isDate($0.date, equalTo: currentMonth, toGranularity: .month) }.reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyExpense: Double {
        transactions.filter { $0.type == .expense && calendar.isDate($0.date, equalTo: currentMonth, toGranularity: .month) }.reduce(0) { $0 + $1.amount }
    }
    
    private var monthlyTotal: Double {
        monthlyIncome - monthlyExpense
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Month Navigation
            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left")
                        .font(.title3.bold())
                        .foregroundColor(Theme.neonGreen)
                }
                Spacer()
                Text(currentMonth.formatted(.dateTime.year().month(.wide)))
                    .font(.headline)
                    .foregroundColor(Theme.neonGreen)
                Spacer()
                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right")
                        .font(.title3.bold())
                        .foregroundColor(Theme.neonGreen)
                }
            }
            .padding()
            
            // Weekdays
            let daysOfWeek = ["일", "월", "화", "수", "목", "금", "토"]
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.caption2)
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.gray)
                }
            }
            .padding(.bottom, 8)
            
            // Calendar Grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(extractDates()) { value in
                    if value.day != -1 {
                        let isSelected = selectedDate == value.date
                        let dailyIncome = transactions.filter { $0.type == .income && calendar.isDate($0.date, inSameDayAs: value.date) }.reduce(0) { $0 + $1.amount }
                        let dailyExpense = transactions.filter { $0.type == .expense && calendar.isDate($0.date, inSameDayAs: value.date) }.reduce(0) { $0 + $1.amount }
                        
                        Button(action: {
                            if isSelected {
                                isShowingFinancialDetail = true
                            } else {
                                selectedDate = value.date
                            }
                        }) {
                            VStack(spacing: 2) {
                                Text("\(value.day)")
                                    .font(.caption2.bold())
                                    .foregroundColor(calendar.isDateInToday(value.date) ? Theme.neonGreen : .white)
                                
                                Group {
                                    if dailyIncome > 0 { Text("\(Int(dailyIncome).formatted())").foregroundColor(.blue) }
                                    if dailyExpense > 0 { Text("\(Int(dailyExpense).formatted())").foregroundColor(.red) }
                                }
                                .font(.system(size: 9, weight: .semibold))
                            }
                            .frame(height: 50)
                            .frame(maxWidth: .infinity)
                            .background(isSelected ? Theme.neonGreen.opacity(0.1) : Color.clear)
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(isSelected ? Theme.neonGreen : Color.clear, lineWidth: 1)
                            )
                        }
                    } else {
                        Spacer().frame(height: 50)
                    }
                }
            }
            .padding(.horizontal)
            
            Divider().background(Color.gray.opacity(0.3)).padding(.vertical)
            
            // Header (Summary) - Below the calendar as requested
            HStack(spacing: 20) {
                SummaryItem(title: "수입", amount: monthlyIncome, color: .blue, isAsset: false)
                SummaryItem(title: "지출", amount: monthlyExpense, color: .red, isAsset: false)
                SummaryItem(title: "합계", amount: monthlyTotal, color: .white, isAsset: false)
                SummaryItem(title: "자산", amount: cumulativeAssets, color: .green, isAsset: true)
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(12)
            .padding(.horizontal)
            
            Spacer()
        }
        .sheet(isPresented: $isShowingFinancialDetail) {
            if let date = selectedDate {
                FinancialDetailView(date: date, transactions: transactions)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct SummaryItem: View {
    let title: String
    let amount: Double
    let color: Color
    let isAsset: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundColor(.gray)
            
            if isAsset {
                Text("\(Int(amount / 10000))만")
                    .font(.caption.bold())
                    .foregroundColor(color)
            } else {
                Text("\(Int(amount).formatted())")
                    .font(.caption.bold())
                    .foregroundColor(color)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

struct FinancialDetailView: View {
    let date: Date
    let transactions: [TransactionRecord]
    @Environment(\.dismiss) private var dismiss
    
    private var filteredTransactions: [TransactionRecord] {
        transactions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
            .sorted(by: { $0.date > $1.date })
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                VStack {
                    if filteredTransactions.isEmpty {
                        Text("금융 기록이 없습니다.")
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        List {
                            ForEach(filteredTransactions) { tx in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(tx.category)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Text(tx.note)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        Text("\(Int(tx.amount).formatted())원")
                                            .font(.headline)
                                            .foregroundColor(tx.type == .income ? .blue : (tx.type == .expense ? .red : .green))
                                        Text(tx.assetMethod)
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                }
                                .listRowBackground(Theme.darkCard)
                            }
                        }
                        .scrollContentBackground(.hidden)
                    }
                }
            }
            .navigationTitle("\(date.formatted(.dateTime.month().day())) 가계부")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("닫기") { dismiss() }
                }
            }
        }
    }
}
