import SwiftUI
import SwiftData
import EventKit

struct DailyDetailView: View {
    let date: Date
    let transactions: [TransactionRecord]
    
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var records: [RoutineRecord]
    
    @AppStorage("customRoutines") private var routinesData: Data = Data()
    @State private var routines: [String] = []
    
    @StateObject private var calendarManager = CalendarManager.shared
    
    // Actions sheet
    @State private var showAddMenu = false
    @State private var showAddChecklist = false
    @State private var showAddSchedule = false
    @State private var isShowingAddTransaction = false
    
    @State private var newRoutineName: String = ""
    @State private var selectedEventForEdit: EKEvent? = nil
    @State private var isShowingEditEventSheet = false
    @State private var isEditing = false
    
    private var todayRecord: RoutineRecord {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateId = formatter.string(from: date)
        
        if let record = records.first(where: { $0.id == dateId }) {
            return record
        } else {
            let newRecord = RoutineRecord(date: date, completedRoutines: [])
            modelContext.insert(newRecord)
            return newRecord
        }
    }
    
    private var dailyTransactions: [TransactionRecord] {
        transactions.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
    
    private var dailyIncome: Double {
        dailyTransactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }
    
    private var dailyExpense: Double {
        dailyTransactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Section 1: Checklist
                        checklistSection
                        
                        // Section 2: Schedules
                        scheduleSection
                        
                        // Section 3: Finances
                        financeSection
                    }
                    .padding()
                }
            }
            .navigationTitle(date.formatted(date: .abbreviated, time: .omitted))
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(isEditing ? "완료" : "편집") {
                        withAnimation { isEditing.toggle() }
                    }
                    .foregroundColor(Theme.neonGreen)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showAddChecklist = true }) {
                            Label("체크리스트 추가", systemImage: "checkmark.circle")
                        }
                        Button(action: { showAddSchedule = true }) {
                            Label("일정 추가", systemImage: "calendar.badge.plus")
                        }
                        Button(action: { isShowingAddTransaction = true }) {
                            Label("수익/지출 추가", systemImage: "wonsign.circle")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(Theme.neonGreen)
                            .font(.title2)
                    }
                }
            }
            .onAppear {
                loadRoutines()
            }
            // Add Checklist Alert
            .alert("새 체크리스트", isPresented: $showAddChecklist) {
                TextField("이름 입력", text: $newRoutineName)
                Button("취소", role: .cancel) { newRoutineName = "" }
                Button("추가") {
                    addRoutine()
                }
            }
            // Add Schedule Sheet
            .sheet(isPresented: $showAddSchedule) {
                EventEditViewWrapper(date: date, eventStore: calendarManager.eventStore)
            }
            // Add Transaction Sheet
            .sheet(isPresented: $isShowingAddTransaction) {
                DetailedAddTransactionView()
                    .presentationDetents([.large])
            }
            // Edit Schedule Sheet
            .sheet(isPresented: $isShowingEditEventSheet) {
                if let event = selectedEventForEdit {
                    EventEditViewController(eventStore: calendarManager.eventStore, event: event)
                }
            }
        }
    }
    
    // MARK: - Sections
    
    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("오늘의 체크리스트")
                .font(.headline)
                .foregroundColor(.white)
            
            if routines.isEmpty {
                Text("체크리스트가 없습니다.")
                    .font(.caption)
                    .foregroundColor(.gray)
            } else {
                ForEach(routines, id: \.self) { routine in
                    HStack {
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
                        
                        .tint(Theme.neonGreen)
                        
                        if isEditing {
                            Spacer()
                            
                            Button(action: {
                                deleteRoutine(routine)
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    
                    Divider().background(Color.gray.opacity(0.3))
                }
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    private var scheduleSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("오늘의 일정")
                .font(.headline)
                .foregroundColor(.white)
            
            let events = calendarManager.events(for: date)
            if events.isEmpty {
                Text("일정이 없습니다.")
                    .font(.caption)
                    .foregroundColor(.gray)
            } else {
                ForEach(events, id: \.eventIdentifier) { event in
                    HStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color(uiColor: UIColor(cgColor: event.calendar.cgColor)))
                            .frame(width: 4, height: 40)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.title)
                                .font(.subheadline)
                                .foregroundColor(.white)
                            
                            if event.isAllDay {
                                Text("하루 종일")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            } else {
                                Text("\(event.startDate.formatted(date: .omitted, time: .shortened)) - \(event.endDate.formatted(date: .omitted, time: .shortened))")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                            }
                        }
                        
                        if isEditing {
                            Spacer()
                            
                            HStack(spacing: 12) {
                                Button(action: {
                                    selectedEventForEdit = event
                                    isShowingEditEventSheet = true
                                }) {
                                    Image(systemName: "pencil")
                                        .foregroundColor(.gray)
                                }
                                
                                Button(action: {
                                    deleteEvent(event)
                                }) {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    
                    Divider().background(Color.gray.opacity(0.3))
                }
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    private var financeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("오늘의 가계부")
                    .font(.headline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("수입: \(dailyIncome, specifier: "%.0f") / 지출: \(dailyExpense, specifier: "%.0f")")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            if dailyTransactions.isEmpty {
                Text("내역이 없습니다.")
                    .font(.caption)
                    .foregroundColor(.gray)
            } else {
                ForEach(dailyTransactions) { transaction in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(transaction.category)
                                .font(.subheadline)
                                .foregroundColor(.white)
                            Text(transaction.note)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("\(transaction.amount, specifier: "%.0f")")
                                .font(.subheadline)
                                .foregroundColor(transaction.type == .income ? Theme.neonGreen : .red)
                            Text(transaction.assetMethod)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.vertical, 4)
                    
                    Divider().background(Color.gray.opacity(0.3))
                }
            }
        }
        .padding()
        .background(Theme.darkCard)
        .cornerRadius(16)
    }
    
    // MARK: - Logic
    
    private func loadRoutines() {
        if let decoded = try? JSONDecoder().decode([String].self, from: routinesData) {
            routines = decoded
        } else {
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
        }
    }
    
    private func deleteRoutine(_ routine: String) {
        // Remove from master list
        routines.removeAll(where: { $0 == routine })
        saveRoutines()
        
        // Remove from today's record if present
        let record = todayRecord
        record.completedRoutines.removeAll(where: { $0 == routine })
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
    }
    
    private func deleteEvent(_ event: EKEvent) {
        do {
            try calendarManager.eventStore.remove(event, span: .thisEvent)
            calendarManager.objectWillChange.send() // Refresh
        } catch {
            print("Failed to delete event: \(error.localizedDescription)")
        }
    }
}

struct EventEditViewWrapper: View {
    let date: Date
    let eventStore: EKEventStore
    
    var body: some View {
        let newEvent = EKEvent(eventStore: eventStore)
        newEvent.startDate = date
        newEvent.endDate = date.addingTimeInterval(3600) // 1 hour later
        return EventEditViewController(eventStore: eventStore, event: newEvent)
    }
}
