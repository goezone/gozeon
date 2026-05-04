import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            RoutineView()
                .tabItem {
                    Label("행동 관리", systemImage: "checkmark.square.fill")
                }
            
            FinanceView()
                .tabItem {
                    Label("자산 관리", systemImage: "chart.pie.fill")
                }
            
            VisionView()
                .tabItem {
                    Label("비전 보드", systemImage: "eye.fill")
                }
            
            NewsletterView()
                .tabItem {
                    Label("인사이트", systemImage: "newspaper.fill")
                }
        }
    }
}

struct MainTabView_Previews: PreviewProvider {
    static var previews: some View {
        MainTabView()
            .preferredColorScheme(.dark)
            .tint(Theme.neonGreen)
    }
}
