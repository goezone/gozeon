import SwiftUI

// 1. 감정 정의 및 색상 매핑
enum EmotionVibe: String, CaseIterable, Codable {
    case joy = "기쁨", love = "사랑", surprise = "놀람", peaceful = "평온"
    case powerful = "당당", sadness = "슬픔", fear = "두려움", anger = "분노"
    case disgust = "거부", empty = "공허"
    
    var color: Color {
        switch self {
        case .joy: return Color(hex: "#FFEB3B")
        case .love: return Color(hex: "#FFF59D")
        case .surprise: return Color(hex: "#4DD0E1")
        case .peaceful: return Color(hex: "#81C784")
        case .powerful: return Color(hex: "#4CAF50")
        case .sadness: return Color(hex: "#2196F3")
        case .fear: return Color(hex: "#FF9800")
        case .anger: return Color(hex: "#F44336")
        case .disgust: return Color(hex: "#9C27B0")
        case .empty: return Color(hex: "#424242")
        }
    }
}

// 2. 감정 색상 블렌딩 및 성취도 광채 결합 뷰 (Refined Vibe Cell)
struct VibeCell: View {
    let selectedEmotions: [EmotionVibe]
    let achievementRate: Double // 0.0 ~ 1.0
    
    @State private var pulseScale: CGFloat = 1.0
    
    private var coreColors: [Color] {
        if selectedEmotions.isEmpty {
            return [.clear, .clear, .clear]
        }
        
        var colors: [Color] = []
        if selectedEmotions.count >= 1 { colors.append(selectedEmotions[0].color) }
        if selectedEmotions.count >= 2 { colors.append(selectedEmotions[1].color) }
        if selectedEmotions.count >= 3 { colors.append(selectedEmotions[2].color) }
        
        while colors.count < 3 {
            colors.append(colors.last ?? colors.first ?? .clear)
        }
        return colors
    }
    
    var body: some View {
        ZStack {
            // 1. 배경: 선택된 감정들의 계층적 방사형 그라데이션
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    RadialGradient(
                        colors: coreColors,
                        center: .center,
                        startRadius: 0,
                        endRadius: 25
                    )
                )
            
            // 2. 테두리: 성취의 완성 (오직 선명한 선으로만 이행률 표시)
            RoundedRectangle(cornerRadius: 8)
                .stroke(Theme.neonGreen.opacity(max(0.1, achievementRate)), lineWidth: 2)
        }
        .frame(width: 40, height: 40)
        .scaleEffect(achievementRate >= 1.0 ? pulseScale : 1.0)
        .onAppear {
            if achievementRate >= 1.0 {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                    pulseScale = 1.05
                }
            }
        }
    }
}
