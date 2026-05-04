import WidgetKit
import SwiftUI
import SwiftData

struct RoutineProvider: TimelineProvider {
    func placeholder(in context: Context) -> RoutineEntry {
        RoutineEntry(date: Date(), routinesCompleted: 2, totalRoutines: 5)
    }

    func getSnapshot(in context: Context, completion: @escaping (RoutineEntry) -> ()) {
        let entry = RoutineEntry(date: Date(), routinesCompleted: 2, totalRoutines: 5)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        // 실제 앱에서는 AppGroup을 통해 SwiftData/UserDefaults에서 최근 데이터 조회
        let entry = RoutineEntry(date: Date(), routinesCompleted: 3, totalRoutines: 5)
        let timeline = Timeline(entries: [entry], policy: .never) // 앱에서 갱신 호출할 때만 갱신되도록
        completion(timeline)
    }
}

struct RoutineEntry: TimelineEntry {
    let date: Date
    let routinesCompleted: Int
    let totalRoutines: Int
}

struct RoutineWidgetEntryView : View {
    var entry: RoutineProvider.Entry

    var body: some View {
        ZStack {
            // 위젯 배경 (반투명 글래스모피즘 느낌을 위해 기본 시스템 머티리얼 사용)
            ContainerRelativeShape()
                .fill(Color(red: 28/255, green: 28/255, blue: 30/255).opacity(0.8))
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Daily Routine")
                    .font(.headline)
                    .foregroundColor(Color(red: 0, green: 255/255, blue: 65/255)) // Theme.neonGreen
                
                HStack(alignment: .bottom) {
                    Text("\(entry.routinesCompleted)")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                    Text("/ \(entry.totalRoutines)")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                        .padding(.bottom, 4)
                }
                
                ProgressView(value: Double(entry.routinesCompleted), total: Double(entry.totalRoutines))
                    .tint(Color(red: 0, green: 255/255, blue: 65/255))
            }
            .padding()
        }
    }
}

// @main // SwiftPM 단일 타겟에서 다중 @main 에러 방지를 위해 임시 주석 처리 (추후 Xcode 프로젝트 전환 시 위젯 익스텐션 타겟으로 분리)
struct RoutineWidget: Widget {
    let kind: String = "RoutineWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RoutineProvider()) { entry in
            RoutineWidgetEntryView(entry: entry)
                // iOS 17 이상에서 위젯 배경 제거 관련
                .containerBackground(Color.black, for: .widget)
        }
        .configurationDisplayName("Goez On Routine")
        .description("Track your daily routines from the Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct RoutineWidget_Previews: PreviewProvider {
    static var previews: some View {
        RoutineWidgetEntryView(entry: RoutineEntry(date: Date(), routinesCompleted: 3, totalRoutines: 5))
            .previewContext(WidgetPreviewContext(family: .systemSmall))
    }
}
