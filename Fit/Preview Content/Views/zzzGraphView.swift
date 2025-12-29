import SwiftUI
import HealthKit
import Charts

// MARK: - Yardımcı Date Uzantısı
extension Date {
    func monthInitial() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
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
    
    private let minimumChartPointWidth: CGFloat = 35
    private let fixedYAxisWidth: CGFloat = 60
    
    // --- GÜNCELLENDİ: 1, 2, 3... şeklinde artan nokta seti ---
    private var increasingPointSet: [(date: Date, value: Double)] {
        let dates = filteredData.map { $0.date }
        var points: [(date: Date, value: Double)] = []
        
        // İlk 10 veri noktası için 1'den 10'a kadar değerler ata
        for i in 0..<min(180, dates.count) {
            points.append((dates[i], calculateExpression(a: Double(i + 1))))
        }
        return points
    }

    private var dynamicChartWidth: CGFloat {
        let pointCount = CGFloat(filteredData.count)
        let screenWidth = UIScreen.main.bounds.width
        let availableWidth = screenWidth - (2 * 16) - fixedYAxisWidth
        return max(availableWidth, pointCount * minimumChartPointWidth)
    }

    private var yAxisMin: Double {
        // Noktalar 1'den başladığı için min değeri buna göre ayarlıyoruz
        return 0
    }
    
    private var yAxisMax: Double {
        let maxWeight = filteredData.map({ $0.weight }).max() ?? 100
        return (maxWeight + 5).rounded(.up)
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
                    
                    // 2. SET: 1,2,3... Artan Noktalar (Turuncu)
                    ForEach(0..<increasingPointSet.count, id: \.self) { index in
                        let point = increasingPointSet[index]
                        PointMark(
                            x: .value("Tarih", point.date),
                            y: .value("Kilo", point.value)
                        )
                        .foregroundStyle(by: .value("Seri", "Artan Noktalar"))
                        .symbolSize(50)
                    }
                    
                    // Hedef Kilo Çizgisi
                    RuleMark(y: .value("Hedef", endWeight))
                        .foregroundStyle(Color.red.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                }
                .chartForegroundStyleScale([
                    "Kilo": .blue,
                    "Artan Noktalar": .orange
                ])
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month, count: 1)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                        AxisValueLabel() {
                            if let date = value.as(Date.self) {
                                Text(date.monthInitial())
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) {
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                    }
                }
                .chartYScale(domain: yAxisMin...yAxisMax)
                .frame(width: dynamicChartWidth, height: 400)
                
            }
            .frame(height: 420)
            
            // Sabit Y Ekseni (Kaydırılamayan alan)
            Chart {
                ForEach(filteredData) { sample in
                    LineMark(x: .value("T", sample.date), y: .value("K", sample.weight))
                }
            }
            .opacity(0)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 5)) { value in
                    AxisValueLabel()
                }
            }
            .chartYScale(domain: yAxisMin...yAxisMax)
            .frame(width: fixedYAxisWidth, height: 400)
            
        }
        .frame(height: 420)
        .padding(.horizontal, 16)
    }
}

// MARK: - Ana Görünüm: GraphView
struct GraphView: View {
    @StateObject private var manager = HealthKitManager()
    
    @AppStorage("startDateString") var storedStartDateString: String = ISO8601DateFormatter().string(from: Calendar.current.date(byAdding: .month, value: -6, to: Date())!)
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
                Text("Kilo Geçmişi Grafiği")
                    .font(.largeTitle.bold())
                    .padding(.top)
                
                if isLoading {
                    ProgressView("Veriler yükleniyor...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if manager.weightHistory.isEmpty {
                    VStack {
                        Image(systemName: "figure.walk")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("Seçilen Tarih Aralığında Kilo Verisi Bulunamadı.")
                            .padding(.top)
                        Text("Health uygulamasında bu tarihler için kilo kaydı girin.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    if #available(iOS 16.0, *) {
                        ChartView(filteredData: filteredData,
                                  startWeight: storedStartWeight,
                                  endWeight: storedEndWeight)
                        .padding(.vertical)
                    } else {
                        VStack(spacing: 12) {
                            Text("Grafik yalnızca iOS 16 veya üzeri sürümlerde destekleniyor.")
                                .multilineTextAlignment(.center)
                                .font(.headline)
                                .foregroundColor(.orange)
                            
                            ForEach(manager.weightHistory) { sample in
                                HStack {
                                    Text("\(sample.date, formatter: dateFormatter)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(sample.weight, specifier: "%.1f") kg")
                                        .font(.caption)
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding()
                    }
                }
                Spacer()
            }
            .navigationTitle("İlerleme Takibi")
            .onAppear { onViewAppear() }
            .alert("HealthKit İzni Gerekli", isPresented: $showingSettingsAlert) {
                Button("Ayarları Aç") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("İptal", role: .cancel) { }
            } message: {
                Text("Kilo verilerinizi görebilmek için Ayarlar > Sağlık kısmından erişim izni vermelisiniz.")
            }
        }
    }
    
    private func onViewAppear() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            manager.requestAuthorization { success in
                if success {
                    loadWeightData()
                } else {
                    showingSettingsAlert = true
                    isLoading = false
                }
            }
        }
    }
    
    private func loadWeightData() {
        guard let dates = dateRange else {
            isLoading = false
            return
        }
        manager.fetchWeightData(startDate: dates.start, endDate: dates.end)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isLoading = false
        }
    }
    
    private var filteredData: [WeightSample] {
        manager.weightHistory.sorted(by: { $0.date < $1.date })
    }
    
    private var dateFormatter: DateFormatter {
        let df = DateFormatter()
        df.dateStyle = .short
        return df
    }
}
