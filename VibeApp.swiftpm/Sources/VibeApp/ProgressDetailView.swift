import SwiftUI
import SwiftData

struct ProgressDetailView: View {
    @Query(sort: \RoutineRecord.date, order: .forward) private var records: [RoutineRecord]
    @State private var selectedTab: Int = 2 // 0: 1개월, 1: 6개월, 2: 12년 (기본값)
    
    var body: some View {
        ZStack {
            Theme.pureBlack.ignoresSafeArea()
            
            VStack(spacing: 20) {
                // 상단 세그먼트 탭
                Picker("진척도 기준", selection: $selectedTab) {
                    Text("올해").tag(0)
                    Text("12년").tag(1)
                    Text("인생(100세)").tag(2)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding()
                
                // 도트 뷰
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if selectedTab == 0 {
                            // 올해: 365개 (1일 = 1칸)
                            HStack {
                                Text("올해 (365일)")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                Text("\(recordsThisYear.count) / 365")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            DotGrid(total: 365, columns: 20, period: .day, records: records)
                            
                        } else if selectedTab == 1 {
                            // 12년: 12 * 52 = 624개 (1주 = 1칸)
                            HStack {
                                Text("12년 진척도 (2026-2038)")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                Text("0 / 624주") // 실제 계산 로직 필요
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            DotGrid(total: 624, columns: 26, period: .week, records: records)
                            
                        } else {
                            // 인생: 100 * 52 = 5200개 (1주 = 1칸)
                            HStack {
                                Text("인생 지층 (100년)")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                Text("0 / 5200주") // 실제 계산 로직 필요
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            DotGrid(total: 5200, columns: 52, period: .week, records: records)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("진척도")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var recordsThisYear: [RoutineRecord] {
        let currentYear = Calendar.current.component(.year, from: Date())
        return records.filter { Calendar.current.component(.year, from: $0.date) == currentYear }
    }
}

// 재사용 가능한 DotGrid 컴포넌트
struct DotGrid: View {
    let total: Int
    let columns: Int
    let period: TrajectoryPeriod
    let records: [RoutineRecord]
    
    enum TrajectoryPeriod { case day, week }
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(6), spacing: 2), count: columns), spacing: 2) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(colorForIndex(index))
                    .frame(width: 6, height: 6)
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(12)
    }
    
    private func colorForIndex(_ index: Int) -> Color {
        // 실제 데이터 연동 로직 (현재는 예시로 첫 데이터만 표시)
        if period == .day && index < records.count {
            let record = records[index]
            let emotions = record.emotions.compactMap { EmotionVibe(rawValue: $0) }
            return emotions.first?.color ?? Theme.neonGreen.opacity(0.8)
        } else if period == .week && index == 0 {
             return Theme.neonGreen.opacity(0.8) // 테스트용 1번째 칸 하이라이트
        }
        return Color.white.opacity(0.05)
    }
}
