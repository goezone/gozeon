import SwiftUI
import SwiftData

struct TrajectoryDotsView: View {
    @Query(sort: \RoutineRecord.date, order: .forward) private var records: [RoutineRecord]
    
    var body: some View {
        VStack(spacing: 32) {
            // 1. 올해 (365일)
            TrajectorySection(title: "올해 (365 Days)", totalDots: 365, columns: 20, period: .day)
            
            // 2. 12년 로드맵 (주단위)
            TrajectorySection(title: "12년 로드맵 (Weekly)", totalDots: 12 * 52, columns: 26, period: .week)
            
            // 3. 인생 지층 (90세 - 주단위)
            TrajectorySection(title: "인생 지층 (90 Years - Weekly)", totalDots: 90 * 52, columns: 52, period: .week)
        }
    }
    
    @ViewBuilder
    private func TrajectorySection(title: String, totalDots: Int, columns: Int, period: PeriodType) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.gray)
            
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(4), spacing: 2), count: columns), spacing: 2) {
                ForEach(0..<totalDots, id: \.self) { index in
                    DotView(index: index, period: period)
                }
            }
        }
    }
    
    enum PeriodType { case day, week }
    
    @ViewBuilder
    private func DotView(index: Int, period: PeriodType) -> some View {
        let color = colorForPeriod(index: index, period: period)
        Circle()
            .fill(color)
            .frame(width: 4, height: 4)
    }
    
    private func colorForPeriod(index: Int, period: PeriodType) -> Color {
        // 실제 데이터 기반 색상 추출 로직
        // 여기서는 예시로 records 배열에서 매칭되는 데이터를 찾습니다.
        // 주단위의 경우 해당 주간의 평균값을 계산할 수 있습니다.
        
        let targetRecord: RoutineRecord? = {
            if period == .day {
                return index < records.count ? records[index] : nil
            } else {
                // 주단위: 단순 index 매칭 (실제 날짜 계산 필요)
                return index < records.count ? records[index] : nil
            }
        }()
        
        guard let record = targetRecord else {
            return Color.white.opacity(0.1)
        }
        
        let emotions = record.emotions.compactMap { EmotionVibe(rawValue: $0) }
        let achievement = Double(record.completedRoutines.count) / 5.0
        
        if emotions.isEmpty {
            return Theme.neonGreen.opacity(0.1 + achievement * 0.4)
        } else {
            return emotions.first?.color.opacity(0.5 + achievement * 0.5) ?? Theme.neonGreen
        }
    }
}
