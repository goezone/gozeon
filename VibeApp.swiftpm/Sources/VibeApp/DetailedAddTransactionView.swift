import SwiftUI
import SwiftData

struct DetailedAddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    var transactionToEdit: TransactionRecord?
    
    @State private var amountString: String = "0"
    @State private var type: TransactionType = .expense
    @State private var category: String = "식비"
    @State private var note: String = ""
    @State private var assetMethod: String = "현금"
    @State private var date: Date = Date()
    
    @AppStorage("expenseCats") private var expenseCatsData: String = "식비,교통,교육,쇼핑,문화,기타"
    @AppStorage("incomeCats") private var incomeCatsData: String = "월급,부수입,보너스,기타"
    @AppStorage("assetCats") private var assetCatsData: String = "주식,적금,청약,보증금,암호화폐,기타"
    
    @State private var showingAddCategoryAlert = false
    @State private var newCategoryName = ""
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case category, note
    }
    
    private var currentCategories: [String] {
        let str: String
        switch type {
        case .expense: str = expenseCatsData
        case .income: str = incomeCatsData
        case .assetAddition: str = assetCatsData
        }
        return str.split(separator: ",").map(String.init)
    }
    
    private var formattedAmount: String {
        guard let value = Double(amountString) else { return amountString }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? amountString
    }
    
    let assetMethods = ["현금", "카드", "은행", "기타"]
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                    // 수익/지출 토글
                    Picker("Type", selection: $type) {
                        Text("지출").tag(TransactionType.expense)
                        Text("수익").tag(TransactionType.income)
                        Text("자산 추가").tag(TransactionType.assetAddition)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .onChange(of: type) { oldValue, newValue in
                        if !currentCategories.contains(category) {
                            category = currentCategories.first ?? ""
                        }
                    }
                    
                        // 금액 표시 (계산기 입력 결과)
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(formattedAmount)
                                .font(.system(size: 60, weight: .bold))
                                .foregroundColor(type == .expense ? .red : Theme.neonGreen)
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                            
                            Text("원")
                                .font(.headline)
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(12)
                        .padding(.horizontal)
                        .onTapGesture {
                            focusedField = nil
                        }
                    
                        // 세부 입력 항목
                        VStack(spacing: 12) {
                            DatePicker("날짜", selection: $date, displayedComponents: .date)
                                .padding()
                                .background(Theme.darkCard)
                                .cornerRadius(12)
                            
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("카테고리")
                                        .foregroundColor(.white)
                                    Spacer()
                                    TextField("입력 또는 선택", text: $category)
                                        .focused($focusedField, equals: .category)
                                        .multilineTextAlignment(.trailing)
                                        .foregroundColor(Theme.neonGreen)
                                    
                                    Menu {
                                        ForEach(currentCategories, id: \.self) { cat in
                                            Button(cat) { category = cat }
                                        }
                                    } label: {
                                        Image(systemName: "list.bullet.indent")
                                            .foregroundColor(Theme.neonGreen)
                                    }
                                }
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack {
                                        ForEach(currentCategories, id: \.self) { cat in
                                            Button(action: { category = cat }) {
                                                Text(cat)
                                                    .font(.caption)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 5)
                                                    .background(category == cat ? Theme.neonGreen.opacity(0.3) : Color.gray.opacity(0.2))
                                                    .foregroundColor(category == cat ? Theme.neonGreen : .white)
                                                    .cornerRadius(12)
                                            }
                                            .contextMenu {
                                                Button(role: .destructive) {
                                                    deleteCategory(cat)
                                                } label: {
                                                    Label("삭제", systemImage: "trash")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                            
                            VStack(spacing: 12) {
                                Picker("결제 수단", selection: $assetMethod) {
                                    ForEach(assetMethods, id: \.self) {
                                        Text($0)
                                    }
                                }
                                .pickerStyle(.menu)
                                
                                Divider().background(Color.gray.opacity(0.3))
                                
                                // 내역(메모) 필드 - 더 잘 보이게 강조
                                HStack {
                                    Image(systemName: "pencil")
                                        .foregroundColor(.gray)
                                    TextField("무엇에 쓰셨나요? (예: 점심 식사, 커피)", text: $note)
                                        .focused($focusedField, equals: .note)
                                        .foregroundColor(.white)
                                }
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    
                    // 커스텀 키패드 (계산기 형태)
                    CustomKeypad(input: $amountString)
                        .padding(.horizontal)
                    
                    Spacer(minLength: 50)
                }
                .padding(.vertical)
            }
        }
            .navigationTitle(transactionToEdit == nil ? "거래 내역 추가" : "거래 내역 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.gray)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveTransaction()
                    }
                    .foregroundColor(Theme.neonGreen)
                    .fontWeight(.bold)
                }
                
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                    .foregroundColor(Theme.neonGreen)
                }
            }
            .onAppear {
                if let tx = transactionToEdit {
                    amountString = String(format: "%.0f", tx.amount)
                    type = tx.type
                    category = tx.category
                    note = tx.note
                    assetMethod = tx.assetMethod
                    date = tx.date
                }
            }
            .alert("새 카테고리 추가", isPresented: $showingAddCategoryAlert) {
                TextField("카테고리 이름", text: $newCategoryName)
                Button("취소", role: .cancel) {
                    newCategoryName = ""
                }
                Button("추가") {
                    addCategory()
                }
            }
        }
    }
    
    private func addCategory() {
        let trimmed = newCategoryName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        
        var cats = currentCategories
        if !cats.contains(trimmed) {
            cats.append(trimmed)
            let newStr = cats.joined(separator: ",")
            switch type {
            case .expense: expenseCatsData = newStr
            case .income: incomeCatsData = newStr
            case .assetAddition: assetCatsData = newStr
            }
            category = trimmed
        }
        newCategoryName = ""
    }
    
    private func deleteCategory(_ cat: String) {
        var cats = currentCategories
        cats.removeAll { $0 == cat }
        let newStr = cats.joined(separator: ",")
        switch type {
        case .expense: expenseCatsData = newStr
        case .income: incomeCatsData = newStr
        case .assetAddition: assetCatsData = newStr
        }
        if category == cat {
            category = currentCategories.first ?? ""
        }
    }
    
    private func saveTransaction() {
        // 자동 카테고리 추가
        let trimmedCat = category.trimmingCharacters(in: .whitespaces)
        if !trimmedCat.isEmpty && !currentCategories.contains(trimmedCat) {
            newCategoryName = trimmedCat
            addCategory()
        }
        
        let amount = Double(amountString) ?? 0.0
        
        if let existing = transactionToEdit {
            existing.amount = amount
            existing.type = type
            existing.category = category
            existing.note = note
            existing.date = date
            existing.assetMethod = assetMethod
        } else {
            let newRecord = TransactionRecord(
                amount: amount,
                type: type,
                category: category,
                note: note,
                date: date,
                assetMethod: assetMethod
            )
            modelContext.insert(newRecord)
        }
        dismiss()
    }
}

// 커스텀 숫자 키패드 뷰
struct CustomKeypad: View {
    @Binding var input: String
    
    let buttons = [
        ["7", "8", "9"],
        ["4", "5", "6"],
        ["1", "2", "3"],
        ["00", "0", "⌫"]
    ]
    
    var body: some View {
        VStack(spacing: 12) {
            ForEach(buttons, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { btn in
                        Button(action: {
                            handleInput(btn)
                        }) {
                            Text(btn)
                                .font(.title)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                    }
                }
            }
        }
    }
    
    private func handleInput(_ btn: String) {
        if btn == "⌫" {
            if input.count > 1 {
                input.removeLast()
            } else {
                input = "0"
            }
        } else {
            if input == "0" {
                if btn == "00" { return }
                input = btn
            } else {
                input += btn
            }
        }
    }
}


