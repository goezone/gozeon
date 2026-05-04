import SwiftUI
import SafariServices

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        return SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

struct NewsletterArticle: Identifiable, Codable, Equatable {
    var id = UUID()
    let title: String
    let summary: String
    let date: String
    let url: String
}

struct NewsletterView: View {
    let articles = [
        NewsletterArticle(title: "리테일 상업 공간의 진화: 왜 경험형 매장인가?", summary: "단순 판매를 넘어 브랜드 경험을 제공하는 공간의 수익 구조 분석. 성수동과 한남동 사례를 중심으로.", date: "2026년 5월 4일", url: "https://www.mk.co.kr/news/realestate"),
        NewsletterArticle(title: "금리 인하 시기의 꼬마빌딩 투자 전략", summary: "금리 하락기, 대출 레버리지를 활용한 상업용 부동산 매입 시 주의점과 가치 평가 방법.", date: "2026년 5월 1일", url: "https://www.hankyung.com/realestate"),
        NewsletterArticle(title: "복합문화공간 브랜딩 핵심 정리", summary: "F&B, 리테일, 그리고 팝업 스토어가 결합된 공간 기획 시 고려해야 할 유동인구 분석과 입점 전략.", date: "2026년 4월 28일", url: "https://land.naver.com/")
    ]
    
    @AppStorage("scrappedArticles") private var scrappedData: Data = Data()
    @State private var selectedURL: URL?
    
    private var scrappedArticles: [NewsletterArticle] {
        if let decoded = try? JSONDecoder().decode([NewsletterArticle].self, from: scrappedData) {
            return decoded
        }
        return []
    }
    
    private func toggleScrap(article: NewsletterArticle) {
        var current = scrappedArticles
        if current.contains(where: { $0.title == article.title }) {
            current.removeAll(where: { $0.title == article.title })
        } else {
            current.append(article)
        }
        if let encoded = try? JSONEncoder().encode(current) {
            scrappedData = encoded
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Theme.pureBlack.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        ForEach(articles) { article in
                            Button(action: {
                                if let url = URL(string: article.url) {
                                    selectedURL = url
                                }
                            }) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(article.date)
                                            .font(.caption)
                                            .foregroundColor(Theme.neonGreen)
                                        Spacer()
                                        Button(action: {
                                            toggleScrap(article: article)
                                        }) {
                                            Image(systemName: scrappedArticles.contains(where: { $0.title == article.title }) ? "bookmark.fill" : "bookmark")
                                                .foregroundColor(Theme.neonGreen)
                                        }
                                    }
                                    
                                    Text(article.title)
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .multilineTextAlignment(.leading)
                                    
                                    Text(article.summary)
                                        .font(.subheadline)
                                        .foregroundColor(.gray)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.darkCard)
                                .cornerRadius(12)
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("인사이트")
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
        }
    }
}

struct URLWrapper: Identifiable {
    let id = UUID()
    let url: URL
}

struct NewsletterView_Previews: PreviewProvider {
    static var previews: some View {
        NewsletterView()
    }
}
