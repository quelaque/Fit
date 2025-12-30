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

// MARK: - iOS 16+ Dinamik & Zoomlanabilir Grafik Görünümü
@available(iOS 16.0, *)
struct ChartView: View {
    let filteredData: [WeightSample]
    let startWeight: Double
    let endWeight: Double
    
    // Zoom için state değişkenleri
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0
    
    private let minimumChartPointWidth: CGFloat = 45
    private let fixedYAxisWidth: CGFloat = 60

    // 1. Turuncu noktaları gün bazlı sonuna kadar hesaplar
    private var increasingPointSet: [(date: Date, value: Double)] {
        guard let firstDate = filteredData.first?.date,
              let lastDate = filteredData.last?.date else { return [] }
        
        var points: [(date: Date, value: Double)] = []
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: firstDate, to: lastDate)
        let totalDays = components.day ?? 0
        
        for i in 0...totalDays {
            if let targetDate = calendar.date(byAdding: .day, value: i, to: firstDate) {
                points.append((targetDate, calculateExpression(a: Double(i + 1))))
            }
        }
        return points
    }

    // 2. Genişliği zoomScale ile çarparak dinamik hale getirir
    private var dynamicChartWidth: CGFloat {
        guard let firstDate = filteredData.first?.date,
              let lastDate = filteredData.last?.date else { return UIScreen.main.bounds.width }
        
        let components = Calendar.current.dateComponents([.day], from: firstDate, to: lastDate)
        let dayCount = CGFloat((components.day ?? 0) + 1)
        
        let baseWidth = max(UIScreen.main.bounds.width - 32, dayCount * minimumChartPointWidth)
        return baseWidth * zoomScale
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
        VStack(alignment: .leading) {
            Text("Yakınlaştırmak için iki parmağınızı kullanın")
                .font(.caption)
                .foregroundColor(.gray)
                .padding(.leading)

            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    Chart {
                        // 1. SET: Mavi Çizgi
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
                            .symbolSize(60 / zoomScale) // Zoom artınca noktaları küçültür
                        }
                        
                        // 2. SET: Turuncu Çizgi (Artık sonuna kadar gidiyor)
                        ForEach(0..<increasingPointSet.count, id: \.self) { index in
                            let point = increasingPointSet[index]
                            LineMark(
                                x: .value("Tarih", point.date),
                                y: .value("Kilo", point.value)
                            )
                            .foregroundStyle(by: .value("Seri", "Artan Noktalar"))
                            .interpolationMethod(.monotone)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                        }
                        
                        RuleMark(y: .value("Hedef", endWeight))
                            .foregroundStyle(Color.red.opacity(0.5))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                    }
                    .chartForegroundStyleScale([
                        "Kilo": Color.blue,
                        "Artan Noktalar": Color.orange
                    ])
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: zoomScale > 2 ? 1 : 7)) { value in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.day().month())
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 5))
                    }
                    .chartYScale(domain: yAxisMin...yAxisMax)
                    .frame(width: dynamicChartWidth, height: 400)
                    .padding(.trailing, fixedYAxisWidth)
                }
                // Zoom Jestini Tanımlıyoruz
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let delta = value / lastZoomScale
                            lastZoomScale = value
                            let newScale = zoomScale * delta
                            // Zoom sınırları (0.5x ile 5x arası)
                            zoomScale = min(max(newScale, 0.5), 5.0)
                        }
                        .onEnded { _ in
                            lastZoomScale = 1.0
                        }
                )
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
