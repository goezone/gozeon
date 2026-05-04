import SwiftUI
import SwiftData

struct EisenhowerMatrixView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TaskItem.createdAt, order: .reverse) private var tasks: [TaskItem]
    
    @State private var isGridView = false
    @State private var showingAddTask = false
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("우선순위 매트릭스")
                    .font(.headline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: {
                    isGridView.toggle()
                }) {
                    Image(systemName: isGridView ? "list.bullet" : "square.grid.2x2")
                        .foregroundColor(Theme.neonGreen)
                        .font(.title3)
                }
                
                Button(action: {
                    showingAddTask = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(Theme.neonGreen)
                        .font(.title3)
                }
            }
            .padding(.horizontal)
            
            if isGridView {
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        MatrixQuadrant(title: "Do", color: .green, type: .doTask, tasks: filteredTasks(urgency: .urgent, importance: .important))
                        MatrixQuadrant(title: "Decide", color: .blue, type: .decideTask, tasks: filteredTasks(urgency: .notUrgent, importance: .important))
                    }
                    HStack(spacing: 8) {
                        MatrixQuadrant(title: "Delegate", color: .orange, type: .delegateTask, tasks: filteredTasks(urgency: .urgent, importance: .notImportant))
                        MatrixQuadrant(title: "Delete", color: .gray, type: .deleteTask, tasks: filteredTasks(urgency: .notUrgent, importance: .notImportant))
                    }
                }
                .padding(.horizontal)
            } else {
                VStack(spacing: 0) {
                    TaskListView(title: "Do (즉시 실행)", color: .green, tasks: filteredTasks(urgency: .urgent, importance: .important))
                    TaskListView(title: "Decide (일정 계획)", color: .blue, tasks: filteredTasks(urgency: .notUrgent, importance: .important))
                    TaskListView(title: "Delegate (위임)", color: .orange, tasks: filteredTasks(urgency: .urgent, importance: .notImportant))
                    TaskListView(title: "Delete (보류/삭제)", color: .gray, tasks: filteredTasks(urgency: .notUrgent, importance: .notImportant))
                }
                .background(Theme.darkCard)
                .cornerRadius(16)
                .padding(.horizontal)
            }
        }
        .sheet(isPresented: $showingAddTask) {
            AddTaskView()
                .presentationDetents([.medium])
        }
    }
    
    private func filteredTasks(urgency: TaskUrgency, importance: TaskImportance) -> [TaskItem] {
        tasks.filter { $0.urgency == urgency && $0.importance == importance && !$0.isCompleted }
    }
}

enum QuadrantType {
    case doTask, decideTask, delegateTask, deleteTask
}

struct MatrixQuadrant: View {
    let title: String
    let color: Color
    let type: QuadrantType
    let tasks: [TaskItem]
    
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(color)
                Spacer()
                Text("\(tasks.count)")
                    .font(.caption2)
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(color.opacity(0.3))
                    .clipShape(Capsule())
            }
            .padding(.bottom, 4)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(tasks) { task in
                        HStack(alignment: .top, spacing: 4) {
                            Button(action: {
                                task.isCompleted.toggle()
                                if task.isCompleted {
                                    CalendarManager.shared.addEvent(title: task.title, date: Date())
                                }
                            }) {
                                Image(systemName: "square")
                                    .font(.caption)
                                    .foregroundColor(color)
                            }
                            Text(task.title)
                                .font(.caption)
                                .foregroundColor(.white)
                                .lineLimit(2)
                            Spacer()
                        }
                    }
                }
            }
            
            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 180)
        .background(color.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
}

struct TaskListView: View {
    let title: String
    let color: Color
    let tasks: [TaskItem]
    
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        if !tasks.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Circle()
                        .fill(color)
                        .frame(width: 8, height: 8)
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 8)
                
                ForEach(tasks) { task in
                    HStack {
                        Button(action: {
                            task.isCompleted.toggle()
                            if task.isCompleted {
                                CalendarManager.shared.addEvent(title: task.title, date: Date())
                            }
                        }) {
                            Image(systemName: "circle")
                                .foregroundColor(color)
                        }
                        
                        Text(task.title)
                            .foregroundColor(.white)
                        
                        Spacer()
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    
                    Divider().background(Color.gray.opacity(0.3))
                }
            }
        }
    }
}

struct AddTaskView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    @State private var title: String = ""
    @State private var urgency: TaskUrgency = .urgent
    @State private var importance: TaskImportance = .important
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("할 일 상세")) {
                    TextField("부동산 공부, 포트폴리오 정리 등...", text: $title)
                }
                
                Section(header: Text("우선순위")) {
                    Picker("긴급도", selection: $urgency) {
                        Text("긴급").tag(TaskUrgency.urgent)
                        Text("여유").tag(TaskUrgency.notUrgent)
                    }
                    .pickerStyle(.segmented)
                    
                    Picker("중요도", selection: $importance) {
                        Text("중요").tag(TaskImportance.important)
                        Text("보통").tag(TaskImportance.notImportant)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("새 할 일")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("추가") {
                        let task = TaskItem(title: title, urgency: urgency, importance: importance)
                        modelContext.insert(task)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
