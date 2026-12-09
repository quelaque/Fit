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
    
    private let minimumChartPointWidth: CGFloat = 14
    private let fixedYAxisWidth: CGFloat = 60

    // 1. Hedef eğrisi: planın başından sonuna kadar her gün
    private var increasingPointSet: [(date: Date, value: Double)] {
        let plan = WeightPlan.current
        return (0...plan.totalDays).map { (plan.date(forDay: $0), plan.weight(atDay: Double($0))) }
    }

    // 2. Genişliği zoomScale ile çarparak dinamik hale getirir
    private var dynamicChartWidth: CGFloat {
        let dayCount = CGFloat(WeightPlan.current.totalDays + 1)
        
        let baseWidth = max(UIScreen.main.bounds.width - 32, dayCount * minimumChartPointWidth)
        return baseWidth * zoomScale
    }

    private var yAxisMin: Double {
        let weightMin = filteredData.map({ $0.weight }).min() ?? endWeight
        let pointsMin = increasingPointSet.map({ $0.value }).min() ?? weightMin
        return max(0, min(weightMin, pointsMin, endWeight) - 2).rounded(.down)
    }
    
    private var yAxisMax: Double {
        let weightMax = filteredData.map({ $0.weight }).max() ?? startWeight
        let pointsMax = increasingPointSet.map({ $0.value }).max() ?? weightMax
        return (max(weightMax, pointsMax) + 2).rounded(.up)
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text("Pinch to zoom")
                .font(.caption)
                .foregroundColor(.gray)
                .padding(.leading)

            HStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    Chart {
                        // 1. SET: Mavi Çizgi
                        ForEach(filteredData) { sample in
                            LineMark(
                                x: .value("Date", sample.date),
                                y: .value("Weight", sample.weight)
                            )
                            .foregroundStyle(by: .value("Series", "Actual"))
                            .interpolationMethod(.monotone)
                            .lineStyle(StrokeStyle(lineWidth: 3))
                            
                            PointMark(
                                x: .value("Date", sample.date),
                                y: .value("Weight", sample.weight)
                            )
                            .foregroundStyle(by: .value("Series", "Actual"))
                            .symbolSize(60 / zoomScale) // Zoom artınca noktaları küçültür
                        }
                        
                        // 2. SET: Turuncu Çizgi (Artık sonuna kadar gidiyor)
                        ForEach(0..<increasingPointSet.count, id: \.self) { index in
                            let point = increasingPointSet[index]
                            LineMark(
                                x: .value("Date", point.date),
                                y: .value("Weight", point.value)
                            )
                            .foregroundStyle(by: .value("Series", "Plan"))
                            .interpolationMethod(.monotone)
                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                        }
                        
                        RuleMark(y: .value("Goal", endWeight))
                            .foregroundStyle(Color.red.opacity(0.5))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                    }
                    .chartForegroundStyleScale([
                        "Actual": Color.blue,
                        "Plan": Color.orange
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
        Group {
            VStack {
                if isLoading {
                    ProgressView("Loading data...")
                } else {
                    if manager.weightHistory.isEmpty {
                        Text("No weight data found in Apple Health yet. Showing your plan only.")
                            .font(.footnote)
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    if #available(iOS 16.0, *) {
                        ChartView(filteredData: filteredData,
                                  startWeight: storedStartWeight,
                                  endWeight: storedEndWeight)
                            .padding()
                    }
                }
            }
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.inline)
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
