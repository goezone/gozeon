import SwiftUI
import SwiftData

struct RoutineView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var records: [RoutineRecord]
    
    // 유저가 설정한 커스텀 루틴 리스트
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @AppStorage("weeklyGoalText") private var weeklyGoalText: String = "1주일 뒤: 인테리어 포트폴리오 업데이트"
    @AppStorage("completedWeeklyGoals") private var completedGoalsData: Data = Data()
    
    @State private var routines: [String] = []
    @State private var newRoutineName: String = ""
    @State private var isAddingRoutine: Bool = false
    @State private var showingEditGoalAlert = false
    @State private var showingNextGoalAlert = false
    @State private var showingVibePicker = false
    @State private var newGoalInput = ""
    
    // 오늘의 기록을 가져오거나 생성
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
                        NavigationLink(destination: TotalProgressView()) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("진척도")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    Text("올해, 12년, 인생 타임라인 보기")
                                        .font(.caption)
                                        .foregroundColor(Theme.neonGreen)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                        }
                        
                        // 오늘의 바이브 (감정 + 성취도)
                        Button(action: { showingVibePicker = true }) {
                            HStack(spacing: 16) {
                                VibeCell(
                                    selectedEmotions: todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) },
                                    achievementRate: achievementRate
                                )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("오늘의 바이브 기록")
                                        .font(.headline)
                                        .foregroundColor(.white)
                                    
                                    if todayRecord.emotions.isEmpty {
                                        Text("오늘의 감정을 기록하고 지층을 쌓으세요.")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    } else {
                                        Text(todayRecord.emotions.joined(separator: ", "))
                                            .font(.caption)
                                            .foregroundColor(Theme.neonGreen)
                                    }
                                }
                                
                                Spacer()
                                
                                Image(systemName: "hand.tap.fill")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Theme.neonGreen.opacity(0.3), lineWidth: todayRecord.emotions.isEmpty ? 1 : 0)
                            )
                        }
                        
                        if !todayRecord.emotions.isEmpty {
                            VibeAffirmationView(
                                emotions: todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) },
                                achievementRate: achievementRate
                            )
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        
                        RoutineGridView(routines: routines, records: records)
                        
                        BehaviorCalendarView()
                        
                        // 미달성 루틴 경고
                        if todayRecord.completedRoutines.count < routines.count && !routines.isEmpty {
                            Text("🚨 나태함은 복리의 저주가 됩니다. 루틴을 완수하세요!")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(8)
                                .frame(maxWidth: .infinity)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(8)
                        }
                        
                        // 1주일 뒤 체크리스트
                        VStack(alignment: .leading, spacing: 16) {
                            Text("1주일 뒤 체크리스트")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                            
                            HStack {
                                Button(action: {
                                    // 완료 처리 로직
                                    saveCompletedGoal(weeklyGoalText)
                                    newGoalInput = ""
                                    showingNextGoalAlert = true
                                }) {
                                    Image(systemName: "circle")
                                        .foregroundColor(.gray)
                                        .font(.title2)
                                }
                                
                                Text(weeklyGoalText)
                                    .foregroundColor(.white)
                                    .onTapGesture {
                                        newGoalInput = weeklyGoalText
                                        showingEditGoalAlert = true
                                    }
                                
                                Spacer()
                            }
                            .padding(.vertical, 4)
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 오늘의 루틴 체크리스트
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("오늘의 체크리스트")
                                    .font(.title3.bold())
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Button(action: {
                                    isAddingRoutine.toggle()
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(Theme.neonGreen)
                                        .font(.title2)
                                }
                            }
                            
                            if isAddingRoutine {
                                HStack {
                                    TextField("새 루틴 추가...", text: $newRoutineName)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .colorScheme(.dark)
                                    
                                    Button("추가") {
                                        addRoutine()
                                    }
                                    .foregroundColor(Theme.neonGreen)
                                    .disabled(newRoutineName.trimmingCharacters(in: .whitespaces).isEmpty)
                                }
                                .padding(.bottom, 8)
                            }
                            
                            if routines.isEmpty {
                                Text("추가된 루틴이 없습니다. + 를 눌러 추가하세요.")
                                    .foregroundColor(.gray)
                                    .padding(.vertical)
                            } else {
                                ForEach(routines, id: \.self) { routine in
                                    Toggle(isOn: Binding(
                                        get: { todayRecord.completedRoutines.contains(routine) },
                                        set: { isCompleted in
                                            toggleRoutine(routine, isCompleted: isCompleted)
                                        }
                                    )) {
                                        Text(routine)
                                            .foregroundColor(.white)
                                    }
                                    .tint(Theme.neonGreen)
                                    .padding(.vertical, 4)
                                    
                                    Divider().background(Color.gray.opacity(0.3))
                                }
                            }
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 아이젠하워 매트릭스
                        EisenhowerMatrixView()
                    }
                    .padding()
                }
            }
            .navigationTitle("행동 관리")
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
            .alert("1주일 뒤 목표 수정", isPresented: $showingEditGoalAlert) {
                TextField("목표", text: $newGoalInput)
                Button("취소", role: .cancel) { }
                Button("저장") {
                    weeklyGoalText = newGoalInput
                }
            }
            .alert("목표 달성 축하합니다!", isPresented: $showingNextGoalAlert) {
                TextField("다음 1주일 목표", text: $newGoalInput)
                Button("나중에") {
                    weeklyGoalText = "1주일 뒤: (목표를 설정해주세요)"
                }
                Button("설정") {
                    weeklyGoalText = newGoalInput.isEmpty ? "1주일 뒤: (목표를 설정해주세요)" : newGoalInput
                }
            } message: {
                Text("달성한 목표는 캘린더에 기록되었습니다.\n다음 1주일 뒤의 목표를 설정해주세요.")
            }
        }
    }
    
    private func saveCompletedGoal(_ title: String) {
        var goals: [CompletedGoal] = []
        if let decoded = try? JSONDecoder().decode([CompletedGoal].self, from: completedGoalsData) {
            goals = decoded
        }
        let newGoal = CompletedGoal(title: title, date: Date())
        goals.append(newGoal)
        if let encoded = try? JSONEncoder().encode(goals) {
            completedGoalsData = encoded
        }
    }
    
    private func loadRoutines() {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            routines = decoded
        } else {
            // 기본 루틴 초기 세팅
            routines = ["스트레칭", "일기 쓰기", "운동", "독서", "명상/확언"]
            saveRoutines()
        }
    }
    
    private func saveRoutines() {
        if let encoded = try? JSONEncoder().encode(routines) {
            routinesData = encoded
        }
    }
    
    private func addRoutine() {
        let trimmed = newRoutineName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty && !routines.contains(trimmed) {
            routines.append(trimmed)
            saveRoutines()
            newRoutineName = ""
            isAddingRoutine = false
        }
    }
    
    private func toggleRoutine(_ routine: String, isCompleted: Bool) {
        let record = todayRecord
        if isCompleted {
            if !record.completedRoutines.contains(routine) {
                record.completedRoutines.append(routine)
            }
        } else {
            record.completedRoutines.removeAll(where: { $0 == routine })
        }
        // SwiftData context is automatically saved when model properties are mutated
    }
}

struct RoutineView_Previews: PreviewProvider {
    static var previews: some View {
        RoutineView()
    }
}
