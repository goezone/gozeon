import SwiftUI

struct VibeAffirmationProvider {
    static func generateAffirmation(emotions: [EmotionVibe], achievementRate: Double) -> String {
        let isPerfect = achievementRate >= 1.0
        let isLow = achievementRate < 0.3
        
        if emotions.contains(.empty) && isPerfect {
            return "마음은 공허해도 몸은 목표를 향해 움직였습니다. 기계적인 절제가 당신을 가장 높은 곳으로 인도할 것입니다."
        }
        
        if emotions.contains(.anger) {
            return "분노의 에너지를 파괴가 아닌 건설에 쓰십시오. 오늘의 루틴 완수가 가장 큰 복수입니다."
        }
        
        if emotions.contains(.joy) || emotions.contains(.love) {
            if isPerfect {
                return "충만한 에너지가 성취로 이어졌습니다. 이 선순환의 흐름을 기억하세요."
            } else {
                return "좋은 기분을 동력 삼아 남은 루틴 하나만 더 밀어붙여 볼까요?"
            }
        }
        
        if emotions.contains(.sadness) || emotions.contains(.fear) {
            return "감정은 구름이고 당신의 의지는 하늘입니다. 구름 뒤의 태양(목표)을 잊지 마세요."
        }
        
        if isPerfect {
            return "완벽한 하루입니다. 당신의 지층에 네온 그린의 광채가 깊게 새겨졌습니다."
        } else if isLow && !emotions.isEmpty {
            return "오늘의 감정이 당신을 붙잡고 있나요? 아주 작은 루틴 하나만으로도 지층은 쌓입니다."
        }
        
        return "당신의 감정과 행동이 기록되고 있습니다. 내일의 당신은 오늘의 지층 위에서 시작합니다."
    }
}

struct VibeAffirmationView: View {
    let emotions: [EmotionVibe]
    let achievementRate: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(Theme.neonGreen)
                Text("Vibe Insight")
                    .font(.headline)
                    .foregroundColor(Theme.neonGreen)
            }
            
            Text(VibeAffirmationProvider.generateAffirmation(emotions: emotions, achievementRate: achievementRate))
                .font(.subheadline)
                .foregroundColor(.white)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.neonGreen.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.neonGreen.opacity(0.3), lineWidth: 1)
        )
    }
}
