import SwiftUI
import SwiftData

struct LifeCalendarView: View {
    @Query private var routineRecords: [RoutineRecord]
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    
    @State private var animatedDayIndex: Int = 0
    @State private var viewMode: ViewMode = .year
    
    enum ViewMode {
        case year
        case life
    }
    
    private let calendar = Calendar.current
    
    private var totalRoutinesCount: Int {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData), !decoded.isEmpty {
            return decoded.count
        }
        return 5
    }
    
    // MARK: - Yearly Data
    private var daysInYear: [Date] {
        let year = calendar.component(.year, from: Date())
        guard let startOfYear = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) else { return [] }
        
        let range = calendar.range(of: .day, in: .year, for: startOfYear)!
        return range.compactMap { day -> Date? in
            calendar.date(byAdding: .day, value: day - 1, to: startOfYear)
        }
    }
    
    private var yearProgressText: String {
        let todayIndex = daysInYear.firstIndex(where: { calendar.isDateInToday($0) }) ?? 0
        let daysLeft = daysInYear.count - todayIndex - 1
        
        // Calculate overall completion % up to today
        var totalCompletion: Double = 0
        for i in 0...todayIndex {
            totalCompletion += completionRate(for: daysInYear[i])
        }
        
        let percentage = todayIndex > 0 ? (totalCompletion / Double(todayIndex + 1)) * 100 : 0
        return String(format: "%.0f%% - %d일 남음", percentage, max(0, daysLeft))
    }
    
    // MARK: - Lifetime Data (90 Years = 4680 Weeks)
    private var weeksInLife: Int { 90 * 52 }
    
    private var currentWeekOfLife: Int {
        // Mock birthdate for now, ideally fetched from user settings
        // Assuming user is 25 years old for visualization purposes
        let ageInWeeks = 25 * 52
        return ageInWeeks
    }
    
    private var lifeProgressText: String {
        let percentage = (Double(currentWeekOfLife) / Double(weeksInLife)) * 100
        let weeksLeft = weeksInLife - currentWeekOfLife
        return String(format: "%.0f%% - %d주 남음", percentage, max(0, weeksLeft))
    }
    
    // MARK: - Body
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                VStack(spacing: 24) {
                    // Header
                    HStack {
                        Picker("View Mode", selection: $viewMode) {
                            Text("1년 (365일)").tag(ViewMode.year)
                            Text("인생 (90년)").tag(ViewMode.life)
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal)
                    }
                    
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack {
                            Text(viewMode == .year ? String(calendar.component(.year, from: Date())) : "Life Calendar")
                                .font(.title.bold())
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            Text(viewMode == .year ? yearProgressText : lifeProgressText)
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                        
                        // Grid
                        if viewMode == .year {
                            yearGrid
                        } else {
                            lifeGrid
                        }
                    }
                    .padding()
                    .background(Theme.darkCard)
                    .cornerRadius(16)
                    .padding(.horizontal)
                    
                    if viewMode == .life {
                        Text("90년의 인생은 4,680주에 불과해요.\n한 줄이 1년, 점 하나가 1주예요.")
                            .font(.caption)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                    
                    Spacer()
                }
            }
            .navigationTitle("Progress")
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear {
                startAnimation()
            }
            .onChange(of: viewMode) { oldValue, newValue in
                startAnimation()
            }
        }
    }
    
    private var yearGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 20)
        
        return LazyVGrid(columns: columns, spacing: 4) {
            ForEach(0..<daysInYear.count, id: \.self) { index in
                let date = daysInYear[index]
                let isPastOrToday = date <= Date()
                let rate = isPastOrToday ? completionRate(for: date) : 0.0
                
                RoundedRectangle(cornerRadius: 2)
                    .fill(
                        index < animatedDayIndex 
                        ? (rate > 0 ? Theme.neonGreen.opacity(rate) : Color.gray.opacity(0.3))
                        : Color.gray.opacity(0.1)
                    )
                    .aspectRatio(1, contentMode: .fit)
            }
        }
    }
    
    private var lifeGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 52)
        
        return LazyVGrid(columns: columns, spacing: 2) {
            ForEach(0..<weeksInLife, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(
                        index < animatedDayIndex
                        ? (index < currentWeekOfLife ? Theme.neonGreen : Color.gray.opacity(0.3))
                        : Color.gray.opacity(0.1)
                    )
                    .aspectRatio(1, contentMode: .fit)
            }
        }
    }
    
    private func completionRate(for date: Date) -> Double {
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
    
    private func startAnimation() {
        animatedDayIndex = 0
        let totalItems = viewMode == .year ? daysInYear.count : weeksInLife
        let targetIndex = viewMode == .year ? (daysInYear.firstIndex(where: { calendar.isDateInToday($0) }) ?? 0) : currentWeekOfLife
        
        // Use a fast timer to animate the filling effect
        Timer.scheduledTimer(withTimeInterval: 0.005, repeats: true) { timer in
            if animatedDayIndex < targetIndex {
                animatedDayIndex += (viewMode == .year ? 5 : 50) // Speed up animation
            } else {
                animatedDayIndex = totalItems // Fill the rest as empty gray
                timer.invalidate()
            }
        }
    }
}
