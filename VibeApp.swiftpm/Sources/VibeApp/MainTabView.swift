import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            MergedHomeView()
                .tabItem {
                    Label("HOME", systemImage: "house.fill")
                }
            
            FinanceView()
                .tabItem {
                    Label("ASSET", systemImage: "creditcard.fill")
                }
            
            CalendarTabView()
                .tabItem {
                    Label("CALENDAR", systemImage: "calendar")
                }
            
            VisionView()
                .tabItem {
                    Label("VISION", systemImage: "target")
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
