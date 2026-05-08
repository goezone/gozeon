import SwiftUI
import SwiftData

struct DailyVibeSelectionView: View {
    @Bindable var record: RoutineRecord
    @Environment(\.dismiss) var dismiss
    
    let columns = [
        GridItem(.adaptive(minimum: 100))
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("오늘의 감정 지층 (Daily Vibe)")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    
                    Text("오늘을 대표하는 감정들을 선택해 주세요. 여러 개 선택 시 지층의 색이 섞입니다.")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                    
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(EmotionVibe.allCases, id: \.self) { emotion in
                            EmotionToggle(emotion: emotion, isSelected: record.emotions.contains(emotion.rawValue)) {
                                if record.emotions.contains(emotion.rawValue) {
                                    record.emotions.removeAll { $0 == emotion.rawValue }
                                } else {
                                    record.emotions.append(emotion.rawValue)
                                }
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 15) {
                        Text("미리보기")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        HStack(spacing: 20) {
                            VibeCell(
                                selectedEmotions: record.emotions.compactMap { EmotionVibe(rawValue: $0) },
                                achievementRate: 0.8 // Dummy achievement for preview
                            )
                            .scaleEffect(1.5)
                            
                            VStack(alignment: .leading) {
                                Text("성취도 광채 + 감정 지층")
                                    .font(.subheadline)
                                    .foregroundColor(.white)
                                Text("네온 그린 광채는 오늘의 성취도를 나타냅니다.")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(12)
                    }
                    .padding(.top, 20)
                }
                .padding()
            }
            .background(Theme.pureBlack)
            .navigationTitle("감정 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") {
                        dismiss()
                    }
                    .foregroundColor(Theme.neonGreen)
                }
            }
        }
    }
}

struct EmotionToggle: View {
    let emotion: EmotionVibe
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Circle()
                    .fill(emotion.color)
                    .frame(width: 30, height: 30)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: isSelected ? 2 : 0)
                    )
                
                Text(emotion.rawValue)
                    .font(.caption)
                    .foregroundColor(isSelected ? .white : .gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? emotion.color.opacity(0.2) : Theme.darkCard)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? emotion.color : Color.clear, lineWidth: 1)
            )
        }
    }
}
