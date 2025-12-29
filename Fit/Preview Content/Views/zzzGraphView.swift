import SwiftUI
import HealthKit
import Charts

// MARK: - Yardımcı Date Uzantısı
extension Date {
    func monthInitial() -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMM")
        let shortMonth = formatter.string(from: self)
        return String(shortMonth.prefix(1)).uppercased()
    }
}

// MARK: - iOS 16+ Dinamik Health App Tarzı Kaydırılabilir Grafik Görünümü
@available(iOS 16.0, *)
struct ChartView: View {
    let filteredData: [WeightSample]
    let startWeight: Double
    let endWeight: Double
    
    private let minimumChartPointWidth: CGFloat = 45
    private let fixedYAxisWidth: CGFloat = 60
    
    // MARK: - DÜZELTİLMİŞ KISIM
        private var increasingPointSet: [(date: Date, value: Double)] {
            guard let firstDate = filteredData.first?.date,
                  let lastDate = filteredData.last?.date else { return [] }
            
            var points: [(date: Date, value: Double)] = []
            
            // İlk gün ile son gün arasındaki farkı hesaplıyoruz
            let calendar = Calendar.current
            let components = calendar.dateComponents([.day], from: firstDate, to: lastDate)
            let totalDays = (components.day ?? 0)
            
            // 0. günden toplam gün sayısına kadar her gün için bir nokta hesaplıyoruz
            for i in 0...totalDays {
                if let targetDate = calendar.date(byAdding: .day, value: i, to: firstDate) {
                    // calculateExpression fonksiyonuna gün indeksini (i+1 veya i) gönderiyoruz
                    points.append((targetDate, calculateExpression(a: Double(i + 1))))
                }
            }
            return points
        }

        private var dynamicChartWidth: CGFloat {
            // Genişlik hesabında artık sadece veri sayısı değil,
            // iki tarih arasındaki toplam gün sayısını baz almalıyız
            let dayCount = CGFloat(increasingPointSet.count)
            let screenWidth = UIScreen.main.bounds.width
            let availableWidth = screenWidth - 32
            return max(availableWidth, dayCount * minimumChartPointWidth)
        }

    private var yAxisMin: Double {
        let weightMin = filteredData.map({ $0.weight }).min() ?? 0
        let pointsMin = increasingPointSet.map({ $0.value }).min() ?? weightMin
        return max(0, min(weightMin, pointsMin, endWeight) - 2).rounded(.down)
    }
    
    private var yAxisMax: Double {
        let weightMax = filteredData.map({ $0.weight }).max() ?? 100
        let pointsMax = increasingPointSet.map({ $0.value }).max() ?? weightMax
        return (max(weightMax, pointsMax) + 2).rounded(.up)
    }

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                Chart {
                    // 1. SET: Ana Kilo Verileri (Mavi)
                    ForEach(filteredData) { sample in
                        LineMark(
                            x: .value("Tarih", sample.date),
                            y: .value("Kilo", sample.weight)
                        )
                        .foregroundStyle(by: .value("Seri", "Kilo"))
                        .interpolationMethod(.monotone)
                        .lineStyle(StrokeStyle(lineWidth: 3))
                        
                        PointMark(
                            x: .value("Tarih", sample.date),
                            y: .value("Kilo", sample.weight)
                        )
                        .foregroundStyle(by: .value("Seri", "Kilo"))
                        .symbolSize(60)
                    }
                    
                    // 2. SET: 1,2,3... Artan Noktalar (Turuncu Eğri)
                    ForEach(0..<increasingPointSet.count, id: \.self) { index in
                        let point = increasingPointSet[index]
                        
                        // Çizgi/Eğri yapısı
                        LineMark(
                            x: .value("Tarih", point.date),
                            y: .value("Kilo", point.value)
                        )
                        .foregroundStyle(by: .value("Seri", "Artan Noktalar"))
                        .interpolationMethod(.monotone) // Yumuşak eğri sağlar
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5])) // Kesikli çizgi (isteğe bağlı)
                        
                        // Noktaları da görmek istersen PointMark kalabilir
                        PointMark(
                            x: .value("Tarih", point.date),
                            y: .value("Kilo", point.value)
                        )
                        .foregroundStyle(by: .value("Seri", "Artan Noktalar"))
                        .symbolSize(30)
                    }
                    
                    // Hedef Kilo Çizgisi
                    RuleMark(y: .value("Hedef", endWeight))
                        .foregroundStyle(Color.red.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                }
                .chartForegroundStyleScale([
                    "Kilo": Color.blue,
                    "Artan Noktalar": Color.orange
                ])
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 7)) { value in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.day().month())
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 5))
                }
                .chartYScale(domain: yAxisMin...yAxisMax)
                .frame(width: dynamicChartWidth, height: 400)
                .padding(.trailing, fixedYAxisWidth) // Sağda boşluk bırak
            }
        }
    }
}

// MARK: - Ana Görünüm: GraphView
struct GraphView: View {
    @StateObject private var manager = HealthKitManager()
    
    @AppStorage("startDateString") var storedStartDateString: String = ISO8601DateFormatter().string(from: Calendar.current.date(byAdding: .month, value: -1, to: Date())!)
    @AppStorage("endDateString") var storedEndDateString: String = ISO8601DateFormatter().string(from: Date())
    @AppStorage("startWeight") var storedStartWeight: Double = 100.0
    @AppStorage("endWeight") var storedEndWeight: Double = 75.0
    
    @State private var showingSettingsAlert = false
    @State private var isLoading = true
    
    private var dateRange: (start: Date, end: Date)? {
        let formatter = ISO8601DateFormatter()
        guard let start = formatter.date(from: storedStartDateString),
              let end = formatter.date(from: storedEndDateString) else { return nil }
        return (start, end)
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if isLoading {
                    ProgressView("Veriler yükleniyor...")
                } else if manager.weightHistory.isEmpty {
                    Text("Veri Bulunamadı")
                } else {
                    if #available(iOS 16.0, *) {
                        ChartView(filteredData: filteredData,
                                  startWeight: storedStartWeight,
                                  endWeight: storedEndWeight)
                            .padding()
                    }
                }
            }
            .navigationTitle("İlerleme")
            .onAppear { onViewAppear() }
        }
    }
    
    private func onViewAppear() {
        manager.requestAuthorization { success in
            if success {
                loadWeightData()
            } else {
                isLoading = false
            }
        }
    }
    
    private func loadWeightData() {
        guard let dates = dateRange else { return }
        manager.fetchWeightData(startDate: dates.start, endDate: dates.end)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            isLoading = false
        }
    }
    
    private var filteredData: [WeightSample] {
        manager.weightHistory.sorted(by: { $0.date < $1.date })
    }
}
