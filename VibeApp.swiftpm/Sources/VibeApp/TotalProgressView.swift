import SwiftUI
import SwiftData

struct TotalProgressView: View {
    @Query private var routineRecords: [RoutineRecord]
    @Environment(\.dismiss) private var dismiss
    
    // 올해 진척도 설정
    private let currentYear = Calendar.current.component(.year, from: Date())
    private var yearStartDate: Date { Calendar.current.date(from: DateComponents(year: currentYear, month: 1, day: 1))! }
    private var totalDaysInYear: Int { Calendar.current.range(of: .day, in: .year, for: Date())?.count ?? 365 }
    
    // 12년 진척도 설정
    private let twelveYearStartDate = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 4))!
    private let twelveYearEndDate = Calendar.current.date(from: DateComponents(year: 2038, month: 5, day: 4))!
    private let twelveYearTotalWeeks = 624 // 12 * 52
    private let totalRoutinesPerWeek = 35.0 // 5 * 7
    
    // 인생 진척도 설정
    private let birthDate = Calendar.current.date(from: DateComponents(year: 1992, month: 7, day: 3))!
    private let lifeTotalWeeks = 5200 // 100년 * 52주
    
    // Helpers
    private func getColorForDay(dayIndex: Int) -> Color {
        let dayDate = Calendar.current.date(byAdding: .day, value: dayIndex, to: yearStartDate)!
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateStr = formatter.string(from: dayDate)
        
        if dayDate > Date() { return Color.gray.opacity(0.1) } // 미래
        
        if let record = routineRecords.first(where: { $0.id == dateStr }) {
            if let emotionStr = record.emotions.first, let emotion = EmotionVibe(rawValue: emotionStr) {
                return emotion.color.opacity(record.completedRoutines.count > 0 ? 1.0 : 0.4)
            }
            return Theme.neonGreen.opacity(record.completedRoutines.count > 0 ? 0.6 : 0.2)
        }
        return Color.gray.opacity(0.2) // 과거인데 기록 없음
    }
    
    private func getColorForWeek(weekIndex: Int) -> Color {
        let weekStartDate = Calendar.current.date(byAdding: .weekOfYear, value: weekIndex, to: twelveYearStartDate)!
        let weekEndDate = Calendar.current.date(byAdding: .day, value: 6, to: weekStartDate)!
        
        if weekStartDate > Date() { return Color.gray.opacity(0.1) } // 미래
        
        let recordsInWeek = routineRecords.filter { record in
            record.date >= weekStartDate && record.date <= weekEndDate
        }
        
        // 해당 주에 가장 많이 기록된 감정 찾기
        let allEmotions = recordsInWeek.flatMap { $0.emotions }
        if let mostFrequent = allEmotions.reduce(into: [:], { $0[$1, default: 0] += 1 }).max(by: { $0.value < $1.value })?.key,
           let emotion = EmotionVibe(rawValue: mostFrequent) {
            return emotion.color
        }
        
        let completedCount = recordsInWeek.reduce(0) { $0 + $1.completedRoutines.count }
        if completedCount > 0 {
            return Theme.neonGreen.opacity(min(1.0, Double(completedCount) / totalRoutinesPerWeek))
        }
        
        return Color.gray.opacity(0.2)
    }
    
    private func getColorForLifeWeek(weekIndex: Int) -> Color {
        let weekDate = Calendar.current.date(byAdding: .weekOfYear, value: weekIndex, to: birthDate)!
        if weekDate > Date() { return Color.gray.opacity(0.1) } // 미래
        return Theme.neonGreen.opacity(0.4)
    }
    
    @State private var selectedTab: Int = 0 // 0: 1년, 1: 12년, 2: 인생
    @State private var animatedCount: Int = 0
    @State private var animationTimer: Timer?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                VStack(spacing: 20) {
                    Picker("진척도", selection: $selectedTab) {
                        Text("올해").tag(0)
                        Text("12년").tag(1)
                        Text("인생(100세)").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .onChange(of: selectedTab) { oldValue, newValue in
                        triggerAnimation()
                    }
                    
                    ScrollView {
                        if selectedTab == 0 {
                            yearlyView
                        } else if selectedTab == 1 {
                            twelveYearView
                        } else {
                            lifeView
                        }
                    }
                }
            }
            .navigationTitle("진척도")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                    }
                }
            }
            .navigationBarBackButtonHidden(true)
            .onAppear {
                triggerAnimation()
            }
        }
    }
    
    private func triggerAnimation() {
        animationTimer?.invalidate()
        animatedCount = 0
        let total = selectedTab == 0 ? totalDaysInYear : (selectedTab == 1 ? twelveYearTotalWeeks : lifeTotalWeeks)
        let step = max(1, total / 60) // 약 60프레임 (1초)만에 채워지도록 설정
        
        animationTimer = Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { timer in
            if animatedCount < total {
                animatedCount = min(total, animatedCount + step)
            } else {
                timer.invalidate()
            }
        }
    }
    
    private var yearlyView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("올해의 진척도")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Spacer()
                let passedDays = Calendar.current.dateComponents([.day], from: yearStartDate, to: Date()).day ?? 0
                Text("\(passedDays)일 / \(totalDaysInYear)일")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 20), spacing: 4) {
                ForEach(0..<totalDaysInYear, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(index < animatedCount ? getColorForDay(dayIndex: index) : Color.clear)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(12)
        }
        .padding()
    }
    
    private var twelveYearView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("12년 진척도 (2026-2038)")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Spacer()
                let passedWeeks = max(0, Calendar.current.dateComponents([.weekOfYear], from: twelveYearStartDate, to: Date()).weekOfYear ?? 0)
                Text("\(passedWeeks)주 / \(twelveYearTotalWeeks)주")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 26), spacing: 4) {
                ForEach(0..<twelveYearTotalWeeks, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(index < animatedCount ? getColorForWeek(weekIndex: index) : Color.clear)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(12)
        }
        .padding()
    }
    
    private var lifeView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("인생의 진척도 (100세)")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                Spacer()
                let livedWeeks = max(0, Calendar.current.dateComponents([.weekOfYear], from: birthDate, to: Date()).weekOfYear ?? 0)
                Text("\(livedWeeks)주 / \(lifeTotalWeeks)주")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 26), spacing: 2) {
                ForEach(0..<lifeTotalWeeks, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(index < animatedCount ? getColorForLifeWeek(weekIndex: index) : Color.clear)
                        .aspectRatio(1, contentMode: .fit)
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(12)
        }
        .padding()
    }
}

struct TotalProgressView_Previews: PreviewProvider {
    static var previews: some View {
        TotalProgressView()
    }
}
