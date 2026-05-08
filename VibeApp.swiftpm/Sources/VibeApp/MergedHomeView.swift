import SwiftUI
import SwiftData

struct MergedHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var records: [RoutineRecord]
    
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @State private var routines: [String] = []
    @State private var showingVibePicker = false
    @State private var showingRoutinePicker = false
    @AppStorage("visionFinalGoal") private var visionFinalGoal: String = "2038년 최종 목표: 사운즈 한남 급 복합공간 완공"
    @State private var showingEventEditor = false
    
    @State private var selectedProgressTab: Int = 1 // 0: 올해, 1: 12년, 2: 인생
    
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
                    VStack(spacing: 28) {
                        // 0. 최상단 고정 목표
                        HStack {
                            Spacer()
                            Text(visionFinalGoal)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(Theme.neonGreen)
                                .multilineTextAlignment(.center)
                            Spacer()
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(12)
                        .padding(.horizontal)
                        
                        // 1. 상단 마스터 헤더 (다이어그램 기반 3분할)
                        HStack(spacing: 0) {
                            headerItem(title: "오늘의 감정", content: emotionPreview) {
                                showingVibePicker = true
                            }
                            Text("+").foregroundColor(.gray).font(.caption)
                            headerItem(title: "오늘의 루틴 (\(Int(achievementRate * 100))%)", content: routinePreview) {
                                // 루틴 선택 페이지로 이동 (RoutineView 시트로 띄우거나 이동)
                                showingRoutinePicker = true
                            }
                            Text("=").foregroundColor(.gray).font(.caption)
                            headerItem(title: "오늘의 바이브", content: vibePreview) {
                                showingVibePicker = true
                            }
                        }
                        .frame(height: 100)
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        .padding(.horizontal)

                        // 2. 인생 지층 & 루틴 기록
                        VStack(alignment: .leading, spacing: 16) {
                            Text("인생 지층 & 루틴 기록")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            RoutineGridView(routines: routines, records: records)
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 3. 성장 궤적 (Bar Graph & Detail Link)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("성장 궤적")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                            }
                            
                            // 세그먼트 컨트롤 스타일 탭
                            HStack(spacing: 12) {
                                progressTabItem(title: "올해", tag: 0)
                                progressTabItem(title: "12년", tag: 1)
                                progressTabItem(title: "인생", tag: 2)
                            }
                            
                            NavigationLink(destination: ProgressDetailView()) {
                                VStack(spacing: 8) {
                                    GeometryReader { geometry in
                                        ZStack(alignment: .leading) {
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(Color.white.opacity(0.1))
                                                .frame(height: 12)
                                            
                                            // Mock progress value based on tab
                                            let progressValue: CGFloat = selectedProgressTab == 0 ? 0.3 : (selectedProgressTab == 1 ? 0.18 : 0.08)
                                            
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(Theme.neonGreen)
                                                .frame(width: geometry.size.width * progressValue, height: 12)
                                        }
                                    }
                                    .frame(height: 12)
                                    
                                    HStack {
                                        Text(selectedProgressTab == 0 ? "올해 달성률" : (selectedProgressTab == 1 ? "12년 달성률" : "인생 달성률"))
                                            .font(.caption2)
                                            .foregroundColor(.gray)
                                        Spacer()
                                        Text(selectedProgressTab == 0 ? "30%" : (selectedProgressTab == 1 ? "18%" : "8%"))
                                            .font(.caption2.bold())
                                            .foregroundColor(Theme.neonGreen)
                                    }
                                }
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(12)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 4. 오늘의 일정 (Calendar Events)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("오늘의 일정")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                Button(action: { showingEventEditor = true }) {
                                    Image(systemName: "plus")
                                        .foregroundColor(Theme.neonGreen)
                                }
                            }
                            
                            let todayEvents = CalendarManager.shared.events(for: Date())
                            if todayEvents.isEmpty {
                                Text("오늘 예정된 일정이 없습니다.")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 10)
                            } else {
                                VStack(spacing: 8) {
                                    ForEach(todayEvents, id: \.self) { event in
                                        HStack(spacing: 12) {
                                            Rectangle()
                                                .fill(Color(uiColor: UIColor(cgColor: event.calendar.cgColor)))
                                                .frame(width: 4)
                                            
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(event.title)
                                                    .font(.caption.bold())
                                                    .foregroundColor(.white)
                                                Text("\(event.startDate.formatted(.dateTime.hour().minute()))")
                                                    .font(.system(size: 8))
                                                    .foregroundColor(.gray)
                                            }
                                            Spacer()
                                        }
                                        .padding(8)
                                        .background(Color.white.opacity(0.05))
                                        .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 5. 우선순위 매트릭스 (Eisenhower Matrix) - Expanded
                        VStack(alignment: .leading, spacing: 16) {
                            Text("우선순위 매트릭스")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            EisenhowerMatrixFixedView()
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        Spacer(minLength: 100)
                    }
                    .padding()
                }
            }
            .navigationTitle("VIBE")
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
            .sheet(isPresented: $showingRoutinePicker) {
                RoutineView()
            }
            .sheet(isPresented: $showingEventEditor) {
                EventEditViewController(eventStore: CalendarManager.shared.eventStore, event: nil)
                    .edgesIgnoringSafeArea(.all)
            }
        }
    }
    
    @ViewBuilder
    private func progressTabItem(title: String, tag: Int) -> some View {
        Button(action: { selectedProgressTab = tag }) {
            Text(title)
                .font(.caption2)
                .padding(.vertical, 6)
                .padding(.horizontal, 12)
                .background(selectedProgressTab == tag ? Theme.neonGreen.opacity(0.2) : Color.clear)
                .foregroundColor(selectedProgressTab == tag ? Theme.neonGreen : .gray)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(selectedProgressTab == tag ? Theme.neonGreen : Color.gray.opacity(0.3), lineWidth: 1)
                )
        }
    }
    
    @ViewBuilder
    private func headerItem<V: View>(title: String, content: V, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
                content
            }
            .frame(maxWidth: .infinity)
        }
    }
    
    private var emotionPreview: some View {
        let emotions = todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) }
        return VibeCell(selectedEmotions: emotions, achievementRate: 0)
            .frame(width: 40, height: 40)
    }
    
    private var routinePreview: some View {
        return Text("\(Int(achievementRate * 100))%")
            .font(.title3.bold())
            .foregroundColor(Theme.neonGreen)
    }
    
    private var vibePreview: some View {
        let emotions = todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) }
        return VibeCell(selectedEmotions: emotions, achievementRate: achievementRate)
            .frame(width: 40, height: 40)
    }
    
    private func loadRoutines() {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            routines = decoded
        }
    }
}
