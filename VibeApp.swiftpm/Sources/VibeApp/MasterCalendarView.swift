import SwiftUI
import SwiftData

enum MasterSection: String, CaseIterable, Codable, Identifiable {
    case emotion = "오늘의 감정"
    case routine = "오늘의 루틴"
    case vibe = "오늘의 바이브"
    case schedule = "오늘의 일정"
    case matrix = "우선순위 매트릭스"
    case diary = "오늘의 일기"
    case ledger = "오늘의 가계부"
    
    var id: String { self.rawValue }
}

struct MasterCalendarView: View {
    let transactions: [TransactionRecord]
    @Query private var routineRecords: [RoutineRecord]
    @Query private var diaryEntries: [DiaryEntry]
    @Query private var tasks: [TaskItem]
    @Environment(\.modelContext) private var modelContext
    
    @State private var currentMonth: Date = Date()
    @State private var selectedDate: Date = Date()
    @State private var isShowingDiaryEditor = false
    @State private var isShowingDailyDetail = false
    @State private var isShowingVibeSelection = false
    @State private var isShowingRoutineView = false
    @State private var isShowingEventEditor = false
    @State private var isEditMode = false
    
    @AppStorage("masterSectionOrder") private var sectionOrderData: Data = Data()
    @State private var sectionOrder: [MasterSection] = MasterSection.allCases
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 0) {
            // 1. 상단 마스터 헤더 (3분할, 인터랙티브)
            HStack(spacing: 0) {
                headerItem(title: "오늘의 감정", content: emotionPreview) {
                    isShowingVibeSelection = true
                }
                Divider().background(Color.gray.opacity(0.3))
                headerItem(title: "오늘의 루틴", content: routinePreview) {
                    isShowingRoutineView = true
                }
                Divider().background(Color.gray.opacity(0.3))
                headerItem(title: "오늘의 바이브", content: vibePreview) {
                    // 바이브 클릭 시에도 기분 선택으로 이동 가능
                    isShowingVibeSelection = true
                }
            }
            .frame(height: 100)
            .background(Theme.darkCard)
            
            // 2. 통합 캘린더 그리드 (ScrollView 기반)
            ScrollView {
                VStack(spacing: 20) {
                    calendarGrid
                    
                    // 3. 섹션 스택
                    VStack(spacing: 12) {
                        ForEach(sectionOrder) { section in
                            sectionView(for: section)
                                .overlay(
                                    Group {
                                        if isEditMode {
                                            HStack {
                                                Spacer()
                                                Image(systemName: "line.3.horizontal")
                                                    .foregroundColor(.gray)
                                                    .padding()
                                            }
                                        }
                                    }
                                )
                        }
                    }
                }
                .padding()
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    Button(action: { isShowingEventEditor = true }) {
                        Image(systemName: "plus")
                    }
                    Button(action: { isShowingDiaryEditor = true }) {
                        Image(systemName: "square.and.pencil")
                    }
                    Button(isEditMode ? "완료" : "편집") {
                        withAnimation { isEditMode.toggle() }
                    }
                }
                .foregroundColor(Theme.neonGreen)
            }
        }
        .onAppear {
            loadSectionOrder()
        }
        .sheet(isPresented: $isShowingVibeSelection) {
            DailyVibeSelectionView(record: todayRecord)
        }
        .sheet(isPresented: $isShowingRoutineView) {
            RoutineView()
        }
        .sheet(isPresented: $isShowingDiaryEditor) {
            DiaryEditorView(date: selectedDate)
        }
        .sheet(isPresented: $isShowingEventEditor) {
            EventEditViewController(eventStore: CalendarManager.shared.eventStore, event: nil)
                .edgesIgnoringSafeArea(.all)
        }
        .sheet(isPresented: $isShowingDailyDetail) {
            DailyDetailView(date: selectedDate, transactions: transactions)
        }
    }
    
    private var todayRecord: RoutineRecord {
        let id = formatDateString(selectedDate)
        return routineRecords.first(where: { $0.id == id }) ?? RoutineRecord(date: selectedDate)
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
        let colors = emotions.isEmpty ? [Color.clear] : emotions.map { $0.color }
        return Circle()
            .fill(colors.count > 1 ? AnyShapeStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(colors.first!))
            .frame(width: 32, height: 32)
    }
    
    private var routinePreview: some View {
        let rate = calculateCompletionRate(for: selectedDate)
        return Text("\(Int(rate * 100))%")
            .font(.title3.bold())
            .foregroundColor(Theme.neonGreen)
    }
    
    private var vibePreview: some View {
        let emotions = todayRecord.emotions.compactMap { EmotionVibe(rawValue: $0) }
        let rate = calculateCompletionRate(for: selectedDate)
        return VibeCell(selectedEmotions: emotions, achievementRate: rate)
            .frame(width: 40, height: 40)
    }
    
    private var calendarGrid: some View {
        VStack(spacing: 8) {
            HStack {
                Button(action: { changeMonth(by: -1) }) {
                    Image(systemName: "chevron.left").padding()
                }
                Spacer()
                Text(currentMonth.formatted(.dateTime.year().month(.wide)))
                    .font(.headline)
                Spacer()
                Button(action: { changeMonth(by: 1) }) {
                    Image(systemName: "chevron.right").padding()
                }
            }
            .foregroundColor(Theme.neonGreen)
            
            let daysOfWeek = ["일", "월", "화", "수", "목", "금", "토"]
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day).font(.caption2).frame(maxWidth: .infinity).foregroundColor(.gray)
                }
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(extractDates()) { value in
                    if value.day != -1 {
                        let isSelected = calendar.isDate(value.date, inSameDayAs: selectedDate)
                        
                        Button(action: {
                            if isSelected {
                                isShowingDailyDetail = true
                            } else {
                                selectedDate = value.date
                            }
                        }) {
                            let isToday = calendar.isDateInToday(value.date)
                            
                            VStack {
                                Text("\(value.day)")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .frame(height: 55)
                            .frame(maxWidth: .infinity)
                            .background(isToday ? Theme.neonGreen.opacity(0.3) : Color.clear)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Theme.neonGreen : Color.clear, lineWidth: 1)
                            )
                        }
                    } else {
                        Spacer().frame(height: 55)
                    }
                }
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    @ViewBuilder
    private func sectionView(for section: MasterSection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(section.rawValue)
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
            }
            
            switch section {
            case .emotion:
                EmotionSelectionSection(date: selectedDate)
            case .routine:
                RoutineGridSection(date: selectedDate)
            case .vibe:
                VibeSummarySection(date: selectedDate)
            case .schedule:
                ScheduleListSection(date: selectedDate)
            case .matrix:
                EisenhowerMatrixFixedView()
            case .diary:
                DiarySummarySection(date: selectedDate)
            case .ledger:
                FinancialLedgerSection(date: selectedDate, transactions: transactions)
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    private func loadSectionOrder() {
        if let decoded = try? JSONDecoder().decode([MasterSection].self, from: sectionOrderData) {
            sectionOrder = decoded
        }
    }
    
    private func saveSectionOrder() {
        if let encoded = try? JSONEncoder().encode(sectionOrder) {
            sectionOrderData = encoded
        }
    }
    
    private func changeMonth(by value: Int) {
        if let newMonth = calendar.date(byAdding: .month, value: value, to: currentMonth) {
            currentMonth = newMonth
        }
    }
    
    private func extractDates() -> [DateValue] {
        var days: [DateValue] = []
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!
        let weekday = calendar.component(.weekday, from: startOfMonth)
        for _ in 0..<(weekday - 1) { days.append(DateValue(day: -1, date: startOfMonth)) }
        let range = calendar.range(of: .day, in: .month, for: startOfMonth)!
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(DateValue(day: day, date: date))
            }
        }
        return days
    }
    
    private func calculateCompletionRate(for date: Date) -> Double {
        let dateString = formatDateString(date)
        guard let record = routineRecords.first(where: { $0.id == dateString }) else { return 0 }
        return Double(record.completedRoutines.count) / 5.0 
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
    
    private func taskColor(for task: TaskItem) -> Color {
        if task.urgency == .urgent && task.importance == .important { return .green }
        if task.urgency == .notUrgent && task.importance == .important { return .blue }
        if task.urgency == .urgent && task.importance == .notImportant { return .orange }
        return .gray
    }
}

// MARK: - Missing Sections & Views
struct EmotionSelectionSection: View {
    let date: Date
    @Query private var records: [RoutineRecord]
    
    var body: some View {
        let id = formatDateString(date)
        let emotions = records.first(where: { $0.id == id })?.emotions ?? []
        HStack {
            if emotions.isEmpty {
                Text("오늘의 감정을 기록해보세요.")
                    .font(.caption)
                    .foregroundColor(.gray)
            } else {
                ForEach(emotions, id: \.self) { emotion in
                    if let vibe = EmotionVibe(rawValue: emotion) {
                        Circle()
                            .fill(vibe.color)
                            .frame(width: 20, height: 20)
                    }
                }
            }
        }
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct RoutineGridSection: View {
    let date: Date
    @Query private var records: [RoutineRecord]
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    
    var body: some View {
        let id = formatDateString(date)
        let record = records.first(where: { $0.id == id })
        let routines = decodeRoutines()
        
        VStack(alignment: .leading, spacing: 4) {
            ForEach(routines, id: \.self) { routine in
                HStack {
                    Image(systemName: record?.completedRoutines.contains(routine) == true ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(record?.completedRoutines.contains(routine) == true ? Theme.neonGreen : .gray)
                    Text(routine)
                        .font(.caption)
                        .foregroundColor(.white)
                }
            }
        }
    }
    
    private func decodeRoutines() -> [String] {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            return decoded
        }
        return []
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct VibeSummarySection: View {
    let date: Date
    @Query private var records: [RoutineRecord]
    
    var body: some View {
        let id = formatDateString(date)
        let record = records.first(where: { $0.id == id })
        let emotions = record?.emotions.compactMap { EmotionVibe(rawValue: $0) } ?? []
        let rate = Double(record?.completedRoutines.count ?? 0) / 5.0
        
        VibeCell(selectedEmotions: emotions, achievementRate: rate)
            .frame(width: 60, height: 60)
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct ScheduleListSection: View {
    let date: Date
    
    var body: some View {
        let events = CalendarManager.shared.events(for: date)
        VStack(alignment: .leading, spacing: 4) {
            if events.isEmpty {
                Text("일정이 없습니다.")
                    .font(.caption)
                    .foregroundColor(.gray)
            } else {
                ForEach(events, id: \.self) { event in
                    Text("• \(event.title ?? "제목 없음")")
                        .font(.caption)
                        .foregroundColor(.white)
                }
            }
        }
    }
}

struct DiarySummarySection: View {
    let date: Date
    @Query private var entries: [DiaryEntry]
    
    var body: some View {
        let id = formatDateString(date)
        if let entry = entries.first(where: { $0.id == id }) {
            Text(entry.content)
                .font(.caption)
                .foregroundColor(.white)
                .lineLimit(3)
        } else {
            Text("기록된 일기가 없습니다.")
                .font(.caption)
                .foregroundColor(.gray)
        }
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

struct FinancialLedgerSection: View {
    let date: Date
    let transactions: [TransactionRecord]
    
    var body: some View {
        let daily = transactions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
        let income = daily.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
        let expense = daily.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        
        HStack {
            Text("수입: \(Int(income).description)")
                .foregroundColor(.blue)
            Spacer()
            Text("지출: \(Int(expense).description)")
                .foregroundColor(.red)
        }
        .font(.caption.bold())
    }
}

struct DiaryEditorView: View {
    let date: Date
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var entries: [DiaryEntry]
    @State private var content: String = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                TextEditor(text: $content)
                    .scrollContentBackground(.hidden)
                    .background(Theme.darkCard)
                    .foregroundColor(.white)
                    .padding()
            }
            .navigationTitle("\(date.formatted(.dateTime.month().day())) 일기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") {
                        saveEntry()
                        dismiss()
                    }
                }
            }
            .onAppear {
                let id = formatDateString(date)
                content = entries.first(where: { $0.id == id })?.content ?? ""
            }
        }
    }
    
    private func saveEntry() {
        let id = formatDateString(date)
        if let existing = entries.first(where: { $0.id == id }) {
            existing.content = content
        } else {
            let newEntry = DiaryEntry(date: date, content: content)
            modelContext.insert(newEntry)
        }
    }
    
    private func formatDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

// Eisenhower Matrix Fixed View (공용으로 이동)
struct EisenhowerMatrixFixedView: View {
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                MatrixQuadrant(title: "실행", color: .green, type: .doTask, tasks: filteredTasks(urgency: .urgent, importance: .important))
                MatrixQuadrant(title: "계획", color: .blue, type: .decideTask, tasks: filteredTasks(urgency: .notUrgent, importance: .important))
            }
            HStack(spacing: 8) {
                MatrixQuadrant(title: "위임", color: .orange, type: .delegateTask, tasks: filteredTasks(urgency: .urgent, importance: .notImportant))
                MatrixQuadrant(title: "제거", color: .gray, type: .deleteTask, tasks: filteredTasks(urgency: .notUrgent, importance: .notImportant))
            }
        }
    }
    
    private func filteredTasks(urgency: TaskUrgency, importance: TaskImportance) -> [TaskItem] {
        tasks.filter { $0.urgency == urgency && $0.importance == importance && !$0.isCompleted }
    }
}
