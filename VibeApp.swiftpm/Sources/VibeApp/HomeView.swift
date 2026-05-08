import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var records: [RoutineRecord]
    
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @State private var routines: [String] = []
    @State private var showingVibePicker = false
    
    private var todayRecord: RoutineRecord {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayId = formatter.string(from: Date())
        
        if let record = records.first(where: { $0.id == todayId }) {
            return record
        } else {
            let newRecord = RoutineRecord(date: Date(), completedRoutines: [], emotions: [])
            modelContext.insert(newRecord)
            return newRecord
        }
    }
    
    private var achievementRate: Double {
        guard !routines.isEmpty else { return 0 }
        return Double(todayRecord.completedRoutines.count) / Double(routines.count)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // 1. AI 팩트 폭격 (Vibe Insight) - 최상단 배치
                        if !todayRecord.emotions.isEmpty {
                            VibeAffirmationView(
                                emotions: todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) },
                                achievementRate: achievementRate
                            )
                        } else {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Image(systemName: "sparkles")
                                        .foregroundColor(Theme.neonGreen)
                                    Text("오늘의 감정을 기록하세요")
                                        .font(.headline)
                                        .foregroundColor(Theme.neonGreen)
                                }
                                Text("감정과 성취가 기록될 때 당신만의 인생 지층이 형성됩니다.")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                        }
                        
                        // 2. 오늘의 바이브 기록 버튼
                        Button(action: { showingVibePicker = true }) {
                            HStack(spacing: 16) {
                                VibeCell(
                                    selectedEmotions: todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) },
                                    achievementRate: achievementRate
                                )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("오늘의 바이브")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    
                                    if todayRecord.emotions.isEmpty {
                                        Text("지금 기분은 어떤가요?")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    } else {
                                        Text(todayRecord.emotions.joined(separator: ", "))
                                            .font(.caption)
                                            .foregroundColor(Theme.neonGreen)
                                    }
                                }
                                Spacer()
                                Image(systemName: "pencil.and.outline")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                        }
                        
                        // 3. 오늘의 일정 (시스템 캘린더)
                        VStack(alignment: .leading, spacing: 16) {
                            Text("오늘의 일정")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                            
                            let todayEvents = CalendarManager.shared.events(for: Date())
                            if todayEvents.isEmpty {
                                Text("오늘 예정된 일정이 없습니다.")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 20)
                            } else {
                                VStack(spacing: 12) {
                                    ForEach(todayEvents, id: \.self) { event in
                                        HStack(spacing: 12) {
                                            Rectangle()
                                                .fill(Color(uiColor: UIColor(cgColor: event.calendar.cgColor)))
                                                .frame(width: 4)
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(event.title)
                                                    .font(.subheadline.bold())
                                                    .foregroundColor(.white)
                                                Text("\(event.startDate.formatted(.dateTime.hour().minute())) - \(event.endDate.formatted(.dateTime.hour().minute()))")
                                                    .font(.caption2)
                                                    .foregroundColor(.gray)
                                            }
                                            Spacer()
                                        }
                                        .padding()
                                        .background(Color.white.opacity(0.05))
                                        .cornerRadius(12)
                                    }
                                }
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        
                        Spacer(minLength: 50)
                    }
                    .padding()
                }
            }
            .navigationTitle("HOME")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .onAppear {
                loadRoutines()
            }
            .sheet(isPresented: $showingVibePicker) {
                DailyVibeSelectionView(record: todayRecord)
            }
        }
    }
    
    private func loadRoutines() {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            routines = decoded
        }
    }
    
}
