import SwiftUI
import HealthKit
import Charts

// MARK: - Date Helper Extension
extension Date {
    func monthInitial() -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("MMM")
        let shortMonth = formatter.string(from: self)
        return String(shortMonth.prefix(1)).uppercased()
    }
}

// MARK: - iOS 16+ Dynamic & Zoomable Chart View
@available(iOS 16.0, *)
struct ChartView: View {
    let filteredData: [WeightSample]
    let startWeight: Double
    let endWeight: Double
    
    // Zoom state
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0
    
    private let minimumChartPointWidth: CGFloat = 14
    private let fixedYAxisWidth: CGFloat = 60

    // 1. Target curve: every day from the start to the end of the plan
    private var increasingPointSet: [(date: Date, value: Double)] {
        let plan = WeightPlan.current
        return (0...plan.totalDays).map { (plan.date(forDay: $0), plan.weight(atDay: Double($0))) }
    }

    // 2. Scales the width by zoomScale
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
                        // Series 1: solid line (actual weight)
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
                            .symbolSize(60 / zoomScale) // Shrinks points as zoom increases
                        }
                        
                        // Series 2: dashed gray line (plan, runs to the end)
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
                            .foregroundStyle(Color.gray.opacity(0.6))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                    }
                    .chartForegroundStyleScale([
                        "Actual": Color.primary,
                        "Plan": Color.gray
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
                // Zoom gesture
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            let delta = value / lastZoomScale
                            lastZoomScale = value
                            let newScale = zoomScale * delta
                            // Zoom limits (0.5x to 5x)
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

// MARK: - Main View: GraphView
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
            .frame(maxHeight: .infinity, alignment: .top)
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
