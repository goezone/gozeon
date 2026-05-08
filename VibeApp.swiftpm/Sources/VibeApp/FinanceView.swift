import SwiftUI
import SwiftData

struct FinanceView: View {
    @State private var selectedTab = 0
    @State private var isShowingAddTransaction = false
    @Query(sort: \TransactionRecord.date, order: .reverse) private var transactions: [TransactionRecord]
    @Query private var routineRecords: [RoutineRecord]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // 상단 탭 (일일, 달력, 통계)
                    Picker("View Mode", selection: $selectedTab) {
                        Text("일일").tag(0)
                        Text("달력").tag(1)
                        Text("통계").tag(2)
                        Text("자산").tag(3)
                    }
                    .pickerStyle(.segmented)
                    .padding()
                    
                    // 선택된 탭에 따른 뷰 표시
                    TabView(selection: $selectedTab) {
                        DailyTransactionView(transactions: transactions)
                            .tag(0)
                        
                        AssetCalendarView(transactions: transactions)
                            .tag(1)
                        
                        StatsTransactionView(transactions: transactions)
                            .tag(2)
                            
                        AssetStatusView(transactions: transactions)
                            .tag(3)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    // 예산 및 미래 가치 경고 영역
                    VStack(spacing: 8) {
                        let currentMonthExpenses = transactions.filter {
                            $0.type == .expense && Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: .month)
                        }.reduce(0) { $0 + $1.amount }
                        
                        if currentMonthExpenses > 700000 {
                            Text("🚨 경고: 이번 달 복합문화공간의 예산이 사라지고 있습니다!")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(8)
                                .frame(maxWidth: .infinity)
                                .background(Color.red.opacity(0.8))
                                .cornerRadius(8)
                        } else {
                            Text("이번 달 생활비 통제 현황: \(currentMonthExpenses, specifier: "%.0f") / 1,000,000")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        let totalAssets = transactions.filter { $0.type == .assetAddition }.reduce(0) { $0 + $1.amount }
                        if totalAssets > 0 {
                            let futureValue = totalAssets * pow(1.08, 12)
                            Text("💡 현재 저축액을 ISA에 12년 투자 시 가치: \(futureValue, specifier: "%.0f")원")
                                .font(.caption)
                                .foregroundColor(Theme.neonGreen)
                        }
                        
                        // 심리적 자산 리포트 (감정-지출 상관관계)
                        VibeFinanceInsightView(transactions: transactions, routineRecords: routineRecords)
                    }
                    .padding()
                }
            }
            .navigationTitle("자산 관리")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        exportToCSV()
                    }) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(Theme.neonGreen)
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        isShowingAddTransaction = true
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(Theme.neonGreen)
                    }
                }
            }
            .sheet(isPresented: $isShowingAddTransaction) {
                DetailedAddTransactionView()
                    .presentationDetents([.large])
            }
        }
    }
    
    private func exportToCSV() {
        var csvText = "Date,Type,Category,Amount,AssetMethod,Note\n"
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        
        for tx in transactions {
            let dateString = formatter.string(from: tx.date)
            let row = "\(dateString),\(tx.type.rawValue),\(tx.category),\(tx.amount),\(tx.assetMethod),\(tx.note)\n"
            csvText.append(row)
        }
        
        // 간단한 공유를 위해 UIActivityViewController 호출
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("Transactions.csv")
        do {
            try csvText.write(to: tempURL, atomically: true, encoding: .utf8)
            let av = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let rootVC = windowScene.windows.first?.rootViewController {
                // 아이패드의 경우 팝오버 설정 필요할 수 있음
                rootVC.present(av, animated: true, completion: nil)
            }
        } catch {
            print("Failed to create CSV file")
        }
    }
}

// 임시 뷰들 (추후 분리 가능)
struct DailyTransactionView: View {
    let transactions: [TransactionRecord]
    @Environment(\.modelContext) private var modelContext
    @State private var transactionToEdit: TransactionRecord?
    
    @State private var isEditMode: Bool = false
    @State private var selection = Set<UUID>()
    
    var body: some View {
        VStack {
            if transactions.isEmpty {
                Text("내역이 없습니다")
                    .foregroundColor(.gray)
            } else {
                HStack {
                    Spacer()
                    Button(action: {
                        isEditMode.toggle()
                        if !isEditMode { selection.removeAll() }
                    }) {
                        Text(isEditMode ? "완료" : "편집")
                            .foregroundColor(Theme.neonGreen)
                            .padding(.horizontal)
                    }
                }
                
                List {
                    ForEach(transactions) { transaction in
                        HStack {
                            if isEditMode {
                                Image(systemName: selection.contains(transaction.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selection.contains(transaction.id) ? Theme.neonGreen : .gray)
                                    .padding(.trailing, 8)
                            }
                            
                            HStack {
                                VStack(alignment: .leading) {
                                    HStack(spacing: 8) {
                                        Text(transaction.date.formatted(.dateTime.month().day()))
                                            .font(.caption.bold())
                                            .foregroundColor(Theme.neonGreen)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 2)
                                            .background(Theme.neonGreen.opacity(0.1))
                                            .cornerRadius(4)
                                        
                                        Text(transaction.category)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                    }
                                    Text(transaction.note)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("\(transaction.amount, specifier: "%.0f")")
                                        .font(.headline)
                                        .foregroundColor(transaction.type == .expense ? .red : Theme.neonGreen)
                                    Text(transaction.assetMethod)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if isEditMode {
                                if selection.contains(transaction.id) {
                                    selection.remove(transaction.id)
                                } else {
                                    selection.insert(transaction.id)
                                }
                            } else {
                                transactionToEdit = transaction
                            }
                        }
                        .listRowBackground(Theme.darkCard)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            modelContext.delete(transactions[index])
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .sheet(item: $transactionToEdit) { tx in
                    DetailedAddTransactionView(transactionToEdit: tx)
                }
                
                if isEditMode {
                    Button(action: deleteSelected) {
                        Text("선택 삭제 (\(selection.count)개)")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(selection.isEmpty ? Color.gray : Color.red)
                            .cornerRadius(12)
                    }
                    .padding()
                    .disabled(selection.isEmpty)
                }
            }
        }
    }
    
    private func deleteSelected() {
        for id in selection {
            if let tx = transactions.first(where: { $0.id == id }) {
                modelContext.delete(tx)
            }
        }
        selection.removeAll()
        isEditMode = false
    }
}


struct FinanceView_Previews: PreviewProvider {
    static var previews: some View {
        FinanceView()
    }
}

struct AssetStatusView: View {
    let transactions: [TransactionRecord]
    @Query private var assetItems: [AssetItem]
    @Environment(\.modelContext) private var modelContext
    
    @AppStorage("assetTargetGoal") private var assetTargetGoal: Double = 40000000
    @State private var showGoalAlert = false
    @State private var newGoalInput = ""
    
    @State private var showAddAssetAlert = false
    @State private var newAssetName = ""
    @State private var newAssetPrincipal = ""
    @State private var newAssetCurrent = ""
    
    var totalAssets: Double {
        transactions.filter { $0.type == .assetAddition }.reduce(0) { $0 + $1.amount }
    }
    
    var progress: Double {
        guard assetTargetGoal > 0 else { return 0 }
        return min(totalAssets / assetTargetGoal, 1.0)
    }
    
    var body: some View {
        VStack(spacing: 24) {
            // 상단 목표 및 현재 자산
            VStack(spacing: 12) {
                HStack {
                    Text("목표 달성률")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.title2.bold())
                        .foregroundColor(Theme.neonGreen)
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(white: 0.2))
                            .frame(height: 24)
                        
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Theme.neonGreen)
                            .frame(width: geometry.size.width * progress, height: 24)
                    }
                }
                .frame(height: 24)
                
                HStack {
                    VStack(alignment: .leading) {
                        Text("현재 모은 자산")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("₩ \(totalAssets, specifier: "%.0f")")
                            .font(.headline)
                            .foregroundColor(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("목표 금액 (탭하여 수정)")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Button(action: {
                            newGoalInput = String(format: "%.0f", assetTargetGoal)
                            showGoalAlert = true
                        }) {
                            Text("₩ \(assetTargetGoal, specifier: "%.0f")")
                                .font(.headline)
                                .foregroundColor(Theme.neonGreen)
                        }
                    }
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(16)
            
            // 남은 금액 안내
            let remaining = max(assetTargetGoal - totalAssets, 0)
            VStack(spacing: 8) {
                Text("목표 달성까지")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                Text("₩ \(remaining, specifier: "%.0f") 남았습니다")
                    .font(.title3.bold())
                    .foregroundColor(.white)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Theme.darkCard)
            .cornerRadius(16)
            
            // 자산 변동 내역
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("자산 변동 내역")
                        .font(.headline)
                        .foregroundColor(.white)
                    Spacer()
                    Button(action: { showAddAssetAlert = true }) {
                        Image(systemName: "plus")
                            .foregroundColor(Theme.neonGreen)
                    }
                }
                
                if assetItems.isEmpty {
                    Text("등록된 자산이 없습니다.")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical)
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(assetItems) { asset in
                                let roi = asset.principal > 0 ? ((asset.currentValue - asset.principal) / asset.principal) * 100 : 0
                                let isPositive = roi >= 0
                                
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(asset.name)
                                            .font(.subheadline.bold())
                                            .foregroundColor(.white)
                                        Text("원금: \(asset.principal, specifier: "%.0f")원")
                                            .font(.caption2)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text("\(asset.currentValue, specifier: "%.0f")원")
                                            .font(.subheadline.bold())
                                            .foregroundColor(isPositive ? .red : .blue) // 한국 주식 시장 관례 (빨강 상승)
                                        Text("\(isPositive ? "+" : "")\(roi, specifier: "%.2f")%")
                                            .font(.caption2)
                                            .foregroundColor(isPositive ? .red : .blue)
                                    }
                                }
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(8)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        modelContext.delete(asset)
                                    } label: {
                                        Label("삭제", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(16)
            
            Spacer()
        }
        .padding()
        .alert("목표 금액 설정", isPresented: $showGoalAlert) {
            TextField("금액", text: $newGoalInput)
                .keyboardType(.numberPad)
            Button("취소", role: .cancel) { }
            Button("저장") {
                if let newGoal = Double(newGoalInput) {
                    assetTargetGoal = newGoal
                }
            }
        } message: {
            Text("새로운 목표 자산 금액을 입력하세요.")
        }
        .alert("자산 추가", isPresented: $showAddAssetAlert) {
            TextField("자산명 (예: 삼성전자)", text: $newAssetName)
            TextField("매수 원금", text: $newAssetPrincipal)
                .keyboardType(.numberPad)
            TextField("현재 가치", text: $newAssetCurrent)
                .keyboardType(.numberPad)
            Button("취소", role: .cancel) {
                newAssetName = ""
                newAssetPrincipal = ""
                newAssetCurrent = ""
            }
            Button("추가") {
                if let principal = Double(newAssetPrincipal), let current = Double(newAssetCurrent), !newAssetName.isEmpty {
                    let newAsset = AssetItem(name: newAssetName, principal: principal, currentValue: current, category: "기타")
                    modelContext.insert(newAsset)
                    newAssetName = ""
                    newAssetPrincipal = ""
                    newAssetCurrent = ""
                }
            }
        }
    }
}

struct VibeFinanceInsightView: View {
    let transactions: [TransactionRecord]
    let routineRecords: [RoutineRecord]
    
    var body: some View {
        if let insight = generateInsight() {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "brain.head.profile")
                    Text("심리적 자산 리포트")
                        .font(.caption.bold())
                }
                .foregroundColor(Theme.neonGreen)
                
                Text(insight)
                    .font(.caption)
                    .foregroundColor(.white)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.neonGreen.opacity(0.1))
                    .cornerRadius(8)
            }
            .padding(.top, 8)
        }
    }
    
    private func generateInsight() -> String? {
        // 최근 30일 데이터 분석
        let thirtyDaysAgo = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let recentTransactions = transactions.filter { $0.date >= thirtyDaysAgo && $0.type == .expense }
        
        // 감정별 지출 합계 계산
        var emotionSpending: [EmotionVibe: Double] = [:]
        
        for tx in recentTransactions {
            let dateStr = formatDate(tx.date)
            if let record = routineRecords.first(where: { $0.id == dateStr }) {
                for emotionStr in record.emotions {
                    if let emotion = EmotionVibe(rawValue: emotionStr) {
                        emotionSpending[emotion, default: 0] += tx.amount
                    }
                }
            }
        }
        
        if let angerSpending = emotionSpending[.anger], angerSpending > 100000 {
            return "사용자님은 '분노' 상태일 때 지출이 늘어나는 경향이 있습니다. 감정이 격할 때는 결제창을 닫고 명상을 먼저 하세요. 사운즈 한남 건립이 늦어질 수 있습니다."
        }
        
        if let sadnessSpending = emotionSpending[.sadness], sadnessSpending > 150000 {
            return "슬픔을 소비로 달래고 계시지는 않나요? 오늘의 지출은 일시적인 위안일 뿐입니다. 기록을 통해 마음의 지층을 먼저 다져보세요."
        }
        
        if let emptySpending = emotionSpending[.empty], emptySpending > 50000 {
            return "공허함을 채우기 위한 무의미한 소비가 포착되었습니다. 소비 대신 루틴 완수를 통해 성취감으로 마음을 채워보세요."
        }
        
        return nil
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
