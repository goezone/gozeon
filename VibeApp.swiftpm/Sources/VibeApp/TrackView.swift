import SwiftUI
import SwiftData

struct TrackView: View {
    @Query private var records: [RoutineRecord]
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @State private var routines: [String] = []
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 28) {
                        // 1. 인생 지층 (Life Strata) & 루틴 Grass
                        VStack(alignment: .leading, spacing: 16) {
                            Text("인생 지층 & 루틴 기록")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                            
                            RoutineGridView(routines: routines, records: records)
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 2. 진척도 (올해, 12년, 인생)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("성장 궤적")
                                    .font(.title3.bold())
                                    .foregroundColor(.white)
                                Spacer()
                                NavigationLink(destination: TotalProgressView()) {
                                    Text("상세보기")
                                        .font(.caption)
                                        .foregroundColor(Theme.neonGreen)
                                }
                            }
                            
                            HStack(spacing: 12) {
                                let currentYear = Calendar.current.component(.year, from: Date())
                                let recordsThisYear = records.filter { Calendar.current.component(.year, from: $0.date) == currentYear }
                                let yearProgress = Double(recordsThisYear.count) / 365.0
                                
                                let twelveYearStart = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 4))!
                                let recordsInRoadmap = records.filter { $0.date >= twelveYearStart }
                                let roadmapProgress = Double(recordsInRoadmap.count) / (365.0 * 12.0)
                                
                                let birthDate = Calendar.current.date(from: DateComponents(year: 1992, month: 7, day: 3))!
                                let recordsInLife = records.filter { $0.date >= birthDate }
                                let lifeProgress = Double(recordsInLife.count) / (365.0 * 100.0)
                                
                                ProgressMiniCard(title: "올해", progress: yearProgress)
                                ProgressMiniCard(title: "12년", progress: roadmapProgress)
                                ProgressMiniCard(title: "인생", progress: lifeProgress)
                            }
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 3. 우선순위 매트릭스 (Eisenhower)
                        VStack(alignment: .leading, spacing: 16) {
                            EisenhowerMatrixView()
                                .frame(minHeight: 400)
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        Spacer(minLength: 50)
                    }
                    .padding()
                }
            }
            .navigationTitle("TRACK")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear {
                loadRoutines()
            }
        }
    }
    
    private func loadRoutines() {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            routines = decoded
        }
    }
}

struct ProgressMiniCard: View {
    let title: String
    let progress: Double
    
    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
            
            ZStack {
                Circle()
                    .stroke(Color.gray.opacity(0.2), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: CGFloat(min(1.0, progress)))
                    .stroke(Theme.neonGreen, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                
                Text("\(Int(min(100, progress * 100)))%")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(width: 44, height: 44)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
