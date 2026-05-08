import SwiftUI
import SwiftData
import PhotosUI

struct VisionView: View {
    @State private var goalProgress: Double = 0.35 // 가상의 예시 35%
    @State private var affirmation: String = "The secret of getting ahead is getting started."
    @Query(sort: \TransactionRecord.date) private var transactions: [TransactionRecord]
    @AppStorage("baseNetWorth") private var baseNetWorth: Double = 47740000
    
    let affirmations = [
        "The secret of getting ahead is getting started.",
        "Your future is created by what you do today, not tomorrow.",
        "Small daily improvements are the key to staggering long-term results.",
        "Discipline equals freedom."
    ]
    
    @AppStorage("completedRoadmapSteps") private var completedStepsData: String = ""
    @AppStorage("scrappedArticles") private var scrappedData: Data = Data()
    @AppStorage("weeklyGoalText") private var weeklyGoalText: String = "1주일 뒤: 인테리어 포트폴리오 업데이트"
    @AppStorage("completedWeeklyGoals") private var completedGoalsData: Data = Data()
    @AppStorage("visionImagePaths") private var visionImagePathsData: Data = Data()
    @AppStorage("baseAssetsData") private var baseAssetsData: Data = Data()
    
    @State private var isShowingNetWorthEditor = false
    @AppStorage("customRoadmapSteps") private var customRoadmapData: Data = Data()
    
    @State private var roadmapSteps: [String] = []
    
    @State private var selectedURL: URL?
    @State private var showingEditGoalAlert = false
    @State private var showingNextGoalAlert = false
    @State private var showingEditRoadmapAlert = false
    @State private var editingRoadmapIndex: Int = 0
    @State private var newGoalInput = ""
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var randomImage: UIImage?
    
    private var completedSteps: Set<Int> {
        let indices = completedStepsData.split(separator: ",").compactMap { Int($0) }
        return Set(indices)
    }
    
    private func toggleStep(_ index: Int) {
        if index == 1 { // 1주일 목표
            saveCompletedGoal(weeklyGoalText)
            CalendarManager.shared.addEvent(title: weeklyGoalText, date: Date())
            newGoalInput = ""
            showingNextGoalAlert = true
            return
        }
        
        var current = completedSteps
        if current.contains(index) {
            current.remove(index)
        } else {
            current.insert(index)
            if index < roadmapSteps.count {
                CalendarManager.shared.addEvent(title: roadmapSteps[index], date: Date())
            }
        }
        completedStepsData = current.map { String($0) }.joined(separator: ",")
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
    
    private var scrappedArticles: [NewsletterArticle] {
        if let decoded = try? JSONDecoder().decode([NewsletterArticle].self, from: scrappedData) {
            return decoded
        }
        return []
    }
    
    private func loadAndSaveImages(from items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        
        Task {
            var newPaths: [String] = []
            if let decoded = try? JSONDecoder().decode([String].self, from: visionImagePathsData) {
                newPaths = decoded
            }
            
            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    let filename = UUID().uuidString + ".jpg"
                    if let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(filename) {
                        if let jpegData = uiImage.jpegData(compressionQuality: 0.8) {
                            try? jpegData.write(to: url)
                            newPaths.append(filename)
                        }
                    }
                }
            }
            
            if let encoded = try? JSONEncoder().encode(newPaths) {
                visionImagePathsData = encoded
            }
            
            selectedItems.removeAll()
            pickRandomImage()
        }
    }
    
    private func pickRandomImage() {
        if let decoded = try? JSONDecoder().decode([String].self, from: visionImagePathsData), !decoded.isEmpty {
            if let randomFilename = decoded.randomElement(),
               let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent(randomFilename),
               let data = try? Data(contentsOf: url),
               let uiImage = UIImage(data: data) {
                DispatchQueue.main.async {
                    self.randomImage = uiImage
                }
            }
        }
    }
    
    private func loadRoadmap() {
        if let decoded = try? JSONDecoder().decode([String].self, from: customRoadmapData), !decoded.isEmpty {
            roadmapSteps = decoded
        } else {
            roadmapSteps = [
                "1일 뒤: 매일 5대 루틴 완수",
                weeklyGoalText,
                "1개월 뒤: ISA/적금 100만 원 투자",
                "3개월 뒤: 부동산/경매 스터디 참여",
                "6개월 뒤: 부수입 파이프라인 구축",
                "12개월 뒤: 첫 부동산 투자 실행 (갭/경매)",
                "3년 뒤: 시드머니 10억 (꼬마빌딩 투자)",
                "7년 뒤: 시드머니 20억 확보 및 PF 대출 실행",
                "10년 뒤: 한남동 부지 매입 및 기본 설계",
                "2038년 최종 목표: 사운즈 한남 급 복합공간 완공"
            ]
        }
        if roadmapSteps.count > 1 {
            roadmapSteps[1] = weeklyGoalText
        }
    }
    
    private func saveRoadmap() {
        if let encoded = try? JSONEncoder().encode(roadmapSteps) {
            customRoadmapData = encoded
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 30) {

                        
                        // 목표와 현실 (상단 꿈, 하단 순자산)
                        VStack(spacing: 16) {
                            Text("최종 목표: 2038년 사운즈 한남 완공")
                                .font(.title3.bold())
                                .foregroundColor(.white)
                            
                            // Image placeholder (Dream image)
                            PhotosPicker(selection: $selectedItems, matching: .images, photoLibrary: .shared()) {
                                if let image = randomImage {
                                    Image(uiImage: image)
                                        .resizable()
                                        .aspectRatio(16/9, contentMode: .fill)
                                        .frame(maxWidth: .infinity)
                                        .clipped()
                                        .cornerRadius(16)
                                        .contentShape(Rectangle())
                                } else {
                                    Rectangle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(height: 200)
                                        .overlay(Text("사운즈 한남 (꿈의 조감도)\n탭하여 사진 업로드").foregroundColor(.gray).multilineTextAlignment(.center))
                                        .cornerRadius(16)
                                }
                            }
                            .onChange(of: selectedItems) { oldItems, newItems in
                                loadAndSaveImages(from: newItems)
                            }
                            
                            NavigationLink(destination: VisionAlbumView()) {
                                HStack {
                                    Image(systemName: "photo.stack")
                                    Text("앨범 모아보기")
                                }
                                .font(.subheadline)
                                .foregroundColor(Theme.neonGreen)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(Theme.pureBlack)
                                .cornerRadius(8)
                            }
                            
                            HStack {
                                Text("현재 순자산")
                                    .font(.subheadline)
                                    .foregroundColor(.gray)
                                Spacer()
                                let totalAssetAdditions = transactions.filter { $0.type == .assetAddition }.reduce(0) { $0 + $1.amount }
                                let currentNetWorthValue = baseNetWorth + totalAssetAdditions
                                Text("₩ \(Int(currentNetWorthValue).formatted())")
                                    .font(.headline)
                                    .foregroundColor(Theme.neonGreen)
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(12)
                            .onTapGesture {
                                isShowingNetWorthEditor = true
                            }
                        }
                        .sheet(isPresented: $isShowingNetWorthEditor) {
                            NetWorthEditorView(baseAssetsData: $baseAssetsData, baseNetWorth: $baseNetWorth)
                        }
                        
                        // 오늘의 확언
                        VStack(spacing: 12) {
                            Text("오늘의 확언")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Text("\"\(affirmation)\"")
                                .font(.headline)
                                .foregroundColor(Theme.neonGreen)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        .padding(.vertical, 24)
                        .frame(maxWidth: .infinity)
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 12년 역설계 로드맵
                        VStack(alignment: .leading, spacing: 16) {
                            Text("12년 역설계 로드맵")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            ForEach(0..<roadmapSteps.count, id: \.self) { index in
                                HStack {
                                    VStack {
                                        Button(action: {
                                            toggleStep(index)
                                        }) {
                                            Image(systemName: completedSteps.contains(index) ? "checkmark.circle.fill" : "circle")
                                                .foregroundColor(completedSteps.contains(index) ? Theme.neonGreen : .gray)
                                                .font(.system(size: 20))
                                        }
                                        
                                        if index != roadmapSteps.count - 1 {
                                            Rectangle()
                                                .fill(Color.gray.opacity(0.3))
                                                .frame(width: 2, height: 24)
                                        }
                                    }
                                    
                                    Text(roadmapSteps[index])
                                        .font(index == roadmapSteps.count - 1 ? .headline : .subheadline)
                                        .foregroundColor(completedSteps.contains(index) ? .gray : (index == roadmapSteps.count - 1 ? Theme.neonGreen : .white))
                                        .strikethrough(completedSteps.contains(index) && index != 1)
                                        .padding(.bottom, index != roadmapSteps.count - 1 ? 20 : 0)
                                        .padding(.leading, 8)
                                        .onTapGesture {
                                            if index == 1 {
                                                newGoalInput = weeklyGoalText
                                                showingEditGoalAlert = true
                                            } else {
                                                editingRoadmapIndex = index
                                                newGoalInput = roadmapSteps[index]
                                                showingEditRoadmapAlert = true
                                            }
                                        }
                                    
                                    Spacer()
                                }
                            }
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        // 스크랩한 인사이트 (디지털 설계도)
                        if !scrappedArticles.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("스크랩한 인사이트 (디지털 설계도)")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                
                                ForEach(scrappedArticles) { article in
                                    Button(action: {
                                        if let url = URL(string: article.url) {
                                            selectedURL = url
                                        }
                                    }) {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(article.title)
                                                .font(.subheadline.bold())
                                                .foregroundColor(Theme.neonGreen)
                                                .multilineTextAlignment(.leading)
                                            Text(article.summary)
                                                .font(.caption)
                                                .foregroundColor(.gray)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                        }
                                        .padding()
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Color.black.opacity(0.3))
                                        .cornerRadius(8)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Theme.neonGreen.opacity(0.3), lineWidth: 1)
                                        )
                                    }
                                }
                            }
                            .padding()
                            .background(Theme.darkCard)
                            .cornerRadius(16)
                        }
                        
                        // 4. 나를 위한 영감 (뉴스레터 병합)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("나의 비전을 위한 영감")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Spacer()
                                NavigationLink(destination: NewsletterView()) {
                                    Text("더 보기")
                                        .font(.caption)
                                        .foregroundColor(Theme.neonGreen)
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("리테일 상업 공간의 진화: 왜 경험형 매장인가?")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.white)
                                Text("단순 판매를 넘어 브랜드 경험을 제공하는 공간의 수익 구조 분석...")
                                    .font(.caption)
                                    .foregroundColor(.gray)
                                    .lineLimit(1)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                        }
                        .padding()
                        .background(Theme.darkCard)
                        .cornerRadius(16)
                        
                        Spacer(minLength: 40)
                    }
                    .padding()
                }
            }
            .navigationTitle("비전 보드")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(Theme.pureBlack, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .sheet(item: Binding<URLWrapper?>(
                get: { selectedURL.map { URLWrapper(url: $0) } },
                set: { selectedURL = $0?.url }
            )) { wrapper in
                SafariView(url: wrapper.url)
            }
            .onAppear {
                affirmation = affirmations.randomElement() ?? affirmations[0]
                pickRandomImage()
                loadRoadmap()
            }
            .alert("로드맵 수정", isPresented: $showingEditRoadmapAlert) {
                TextField("새로운 목표를 입력하세요", text: $newGoalInput)
                Button("취소", role: .cancel) { }
                Button("저장") {
                    roadmapSteps[editingRoadmapIndex] = newGoalInput
                    saveRoadmap()
                }
            } message: {
                Text("선택하신 단계의 목표를 자유롭게 수정할 수 있습니다.")
            }
            .alert("1주일 뒤 목표 수정", isPresented: $showingEditGoalAlert) {
                TextField("목표", text: $newGoalInput)
                Button("취소", role: .cancel) { }
                Button("저장") {
                    weeklyGoalText = newGoalInput
                    if roadmapSteps.count > 1 {
                        roadmapSteps[1] = weeklyGoalText
                        saveRoadmap()
                    }
                }
            }
            .alert("목표 달성 축하합니다!", isPresented: $showingNextGoalAlert) {
                TextField("다음 1주일 목표", text: $newGoalInput)
                Button("나중에") {
                    weeklyGoalText = "1주일 뒤: (목표를 설정해주세요)"
                    if roadmapSteps.count > 1 {
                        roadmapSteps[1] = weeklyGoalText
                        saveRoadmap()
                    }
                }
                Button("설정") {
                    weeklyGoalText = newGoalInput.isEmpty ? "1주일 뒤: (목표를 설정해주세요)" : newGoalInput
                    if roadmapSteps.count > 1 {
                        roadmapSteps[1] = weeklyGoalText
                        saveRoadmap()
                    }
                }
            } message: {
                Text("달성한 목표는 캘린더에 기록되었습니다.\n다음 1주일 뒤의 목표를 설정해주세요.")
            }
        }
    }
}

struct BaseAsset: Identifiable, Codable {
    var id = UUID()
    var name: String
    var amount: Double
}

struct NetWorthEditorView: View {
    @Binding var baseAssetsData: Data
    @Binding var baseNetWorth: Double
    @Environment(\.dismiss) private var dismiss
    
    @State private var assets: [BaseAsset] = []
    @State private var newName = ""
    @State private var newAmount = ""
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                VStack {
                    List {
                        Section("자산 구성 내역") {
                            ForEach(assets) { asset in
                                HStack {
                                    Text(asset.name)
                                        .foregroundColor(.white)
                                    Spacer()
                                    Text("₩ \(Int(asset.amount).formatted())")
                                        .foregroundColor(Theme.neonGreen)
                                }
                                .listRowBackground(Theme.darkCard)
                            }
                            .onDelete(perform: deleteAsset)
                        }
                        
                        Section("새 자산 추가") {
                            HStack {
                                TextField("항목 (예: 보증금)", text: $newName)
                                    .foregroundColor(.white)
                                TextField("금액", text: $newAmount)
                                    .keyboardType(.numberPad)
                                    .foregroundColor(Theme.neonGreen)
                                    .multilineTextAlignment(.trailing)
                                
                                Button(action: addAsset) {
                                    Image(systemName: "plus.circle.fill")
                                        .foregroundColor(Theme.neonGreen)
                                }
                            }
                            .listRowBackground(Theme.darkCard)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    
                    VStack(spacing: 8) {
                        Text("총 기초 자산액")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("₩ \(Int(assets.reduce(0) { $0 + $1.amount }).formatted())")
                            .font(.title2.bold())
                            .foregroundColor(Theme.neonGreen)
                    }
                    .padding()
                }
            }
            .navigationTitle("기초 자산 편집")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") {
                        saveAssets()
                        dismiss()
                    }
                    .foregroundColor(Theme.neonGreen)
                }
            }
            .onAppear(perform: loadAssets)
        }
    }
    
    private func loadAssets() {
        if let decoded = try? JSONDecoder().decode([BaseAsset].self, from: baseAssetsData) {
            assets = decoded
        } else {
            // Default initial state
            assets = [BaseAsset(name: "초기 자산", amount: 47740000)]
        }
    }
    
    private func saveAssets() {
        if let encoded = try? JSONEncoder().encode(assets) {
            baseAssetsData = encoded
            baseNetWorth = assets.reduce(0) { $0 + $1.amount }
        }
    }
    
    private func addAsset() {
        let amount = Double(newAmount) ?? 0
        guard !newName.isEmpty && amount > 0 else { return }
        let newAsset = BaseAsset(name: newName, amount: amount)
        assets.append(newAsset)
        newName = ""
        newAmount = ""
    }
    
    private func deleteAsset(at offsets: IndexSet) {
        assets.remove(atOffsets: offsets)
    }
}

struct CompletedGoal: Identifiable, Codable {
    var id = UUID()
    let title: String
    let date: Date
}

struct VisionView_Previews: PreviewProvider {
    static var previews: some View {
        VisionView()
    }
}
