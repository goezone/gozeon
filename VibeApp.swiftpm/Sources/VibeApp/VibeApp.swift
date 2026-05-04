import SwiftUI
import SwiftData

@main
struct VibeApp: App {
    var body: some Scene {
        WindowGroup {
            MainTabView()
                // 강제 다크모드
                .preferredColorScheme(.dark)
                // 전체 앱의 틴트 컬러를 네온 그린으로 설정
                .tint(Theme.neonGreen)
                // SwiftData 모델 컨테이너 주입
                .modelContainer(RoutineStore.shared.container)
        }
    }
}
