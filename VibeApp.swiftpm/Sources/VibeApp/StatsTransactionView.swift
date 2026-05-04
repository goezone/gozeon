import SwiftUI
import Charts

struct StatsTransactionView: View {
    let transactions: [TransactionRecord]
    
    // 지출 카테고리별 데이터만 필터링 및 합산
    var categoryTotals: [(category: String, amount: Double)] {
        let expenses = transactions.filter { $0.type == .expense }
        let grouped = Dictionary(grouping: expenses, by: { $0.category })
        let totals = grouped.map { (key, value) in
            (category: key, amount: value.reduce(0) { $0 + $1.amount })
        }
        return totals.sorted { $0.amount > $1.amount }
    }
    
    var totalIncome: Double {
        transactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }
    
    var totalExpense: Double {
        transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }
    
    var body: some View {
        VStack(spacing: 24) {
            // 수입/지출 총액 요약
            HStack {
                VStack(alignment: .leading) {
                    Text("총 수입")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(totalIncome, specifier: "%.0f")")
                        .font(.headline)
                        .foregroundColor(Theme.neonGreen)
                }
                Spacer()
                VStack(alignment: .trailing) {
                    Text("총 지출")
                        .font(.caption)
                        .foregroundColor(.gray)
                    Text("\(totalExpense, specifier: "%.0f")")
                        .font(.headline)
                        .foregroundColor(.red)
                }
            }
            .padding()
            .background(Theme.darkCard)
            .cornerRadius(12)
            .padding(.horizontal)
            
            // 카테고리별 지출 비율 (원형 차트)
            if categoryTotals.isEmpty {
                Spacer()
                Text("지출 내역이 없습니다")
                    .foregroundColor(.gray)
                Spacer()
            } else {
                Chart {
                    ForEach(categoryTotals, id: \.category) { item in
                        SectorMark(
                            angle: .value("Amount", item.amount),
                            innerRadius: .ratio(0.6),
                            angularInset: 1.5
                        )
                        .foregroundStyle(item.category == categoryTotals.first?.category ? .red : .gray)
                        .annotation(position: .overlay) {
                            Text("\(Int(item.amount / totalExpense * 100))%")
                                .font(.caption2.bold())
                                .foregroundColor(.white)
                        }
                    }
                }
                .frame(height: 250)
                .padding()
                
                if let maxCategory = categoryTotals.first?.category {
                    Text("🤖 AI 경고: 이번 달 '\(maxCategory)' 지출이 가장 높습니다. 절약이 필요합니다!")
                        .font(.caption.bold())
                        .foregroundColor(.red)
                        .padding(.horizontal)
                }
                
                // 카테고리 범례 리스트
                List {
                    ForEach(categoryTotals, id: \.category) { item in
                        HStack {
                            Text(item.category)
                                .foregroundColor(.white)
                            Spacer()
                            Text("\(item.amount, specifier: "%.0f")")
                                .foregroundColor(.gray)
                        }
                        .listRowBackground(Theme.darkCard)
                    }
                }
                .scrollContentBackground(.hidden)
            }
        }
        .padding(.top)
    }
}
