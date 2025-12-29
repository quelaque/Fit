import SwiftUI
import HealthKit
import Charts



// MARK: - Yardımcı Date Uzantısı (Health App'teki kısa etiketler için)

extension Date {
    // Ayın ilk harfini döndürür (Örn: "J", "F", "M")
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
    
    // Her bir veri noktası için tahmini minimum genişlik
    private let minimumChartPointWidth: CGFloat = 35
    
    // Y ekseni etiketleri için ayrılan sabit genişlik
    private let fixedYAxisWidth: CGFloat = 60
    
    // Dinamik Grafik Genişliği Hesaplaması
    private var dynamicChartWidth: CGFloat {
        let pointCount = CGFloat(filteredData.count)
        let screenWidth = UIScreen.main.bounds.width
        
        // Ekran genişliğinden, kenar boşlukları (2x16) ve sabit Y ekseni genişliğini çıkar.
        let availableWidth = screenWidth - (2 * 16) - fixedYAxisWidth
        
        // Grafiğin kaydırmayı tetiklemesi için gereken minimum genişlik.
        return max(availableWidth, pointCount * minimumChartPointWidth)
    }

    // Y ekseni aralığını dinamik olarak belirlemek için
    private var yAxisMin: Double {
        guard let minWeight = filteredData.map({ $0.weight }).min() else { return 0 }
        // En düşük kilodan biraz daha azını başlangıç noktası yap
        return (minWeight - 5).rounded(.down)
    }
    
    private var yAxisMax: Double {
        guard let maxWeight = filteredData.map({ $0.weight }).max() else { return 100 }
        // En yüksek kilodan biraz daha fazlasını bitiş noktası yap
        return (maxWeight + 5).rounded(.up)
    }

    var body: some View {
        // Sabit Y Ekseni için Grafiği ve Etiketleri ayıran ana HStack
        HStack(spacing: 0) {
            
            // 1. Kaydırılabilir Grafik Alanı (Grid Çizgileri ve X Ekseni Etiketleri)
            ScrollView(.horizontal, showsIndicators: false) {
                Chart {
                    ForEach(filteredData) { sample in
                        // Kilo Çizgisi
                        LineMark(
                            x: .value("Tarih", sample.date),
                            y: .value("Kilo", sample.weight)
                        )
                        .foregroundStyle(.blue)
                        .interpolationMethod(.monotone) // Yumuşak eğri için
                        .lineStyle(StrokeStyle(lineWidth: 3))
                        
                        // Veri Noktaları
                        PointMark(
                            x: .value("Tarih", sample.date),
                            y: .value("Kilo", sample.weight)
                        )
                        .foregroundStyle(.blue)
                        .symbolSize(80)
                    }
                    
                    // Hedef Kilo Çizgisi
                    RuleMark(y: .value("Hedef", endWeight))
                        .foregroundStyle(Color.red.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                }
                // X Ekseni Etiketleri: Sadece ayların baş harflerini göster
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
                // Y Ekseni Çizgileri: Sadece grid çizgilerini göster, Etiketler kaldırıldı
                .chartYAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) {
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                        // AxisValueLabel() kaldırıldı, sağdaki sabit Chart'a taşındı
                    }
                }
                .chartYScale(domain: yAxisMin...yAxisMax)
                
                // Dinamik genişliği uygulayın
                .frame(width: dynamicChartWidth, height: 400) // Yükseklik 400 yapıldı
                
            } // ScrollView sonu
            .frame(height: 420) // Yükseklik 420 yapıldı
            
            // 2. Sabit Y Ekseni Etiketleri Alanı (Kaydırılmaz)
            // Sadece Y ekseni etiketlerini (değer etiketlerini) gösteren ikinci bir Chart
            Chart {
                // Etiketleri doğru konumlandırmak için hayali LineMark (grafikle aynı veriyi kullanır)
                ForEach(filteredData) { sample in
                    LineMark(
                        x: .value("Tarih", sample.date),
                        y: .value("Kilo", sample.weight)
                    )
                    .opacity(0) // Çizgiyi gizle
                }
            }
            .chartXAxis(.hidden) // X eksenini tamamen gizle
            // Y ekseni: Etiketleri sağ tarafta ve konumları Chart'takiyle aynı olacak şekilde göster.
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 5)) { value in
                    AxisValueLabel()
                    // Grid çizgileri kaldırıldı
                }
            }
            .chartYScale(domain: yAxisMin...yAxisMax)
            .frame(width: fixedYAxisWidth, height: 400) // Yükseklik 400 yapıldı
            
        } // HStack sonu
        .frame(height: 420) // Genel kapsayıcı yükseklik 420 yapıldı
        .padding(.horizontal, 16) // Ekran kenar boşlukları (Grafik ve Sabit Y ekseni dahil)
    }
}

// MARK: - Ana Görünüm: GraphView

struct GraphView: View {
    @StateObject private var manager = HealthKitManager()
    
    // Varsayılan AppStorage değerleri HealthKitManager tarafından kullanılacaktır.
    // (Gerçek bir uygulamada bu değerler ayarlardan gelmelidir)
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
                        // iOS 16 Altı için yedek görünüm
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
                    // Simülasyon olduğu için bu kod iOS ortamında çalışacaktır.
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
        // Authorization ve veri yükleme için gecikme eklendi (kullanıcı deneyimi simülasyonu)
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
            print("Geçersiz tarih aralığı.")
            isLoading = false
            return
        }
        manager.fetchWeightData(startDate: dates.start, endDate: dates.end)
        // Veri yüklendikten sonra yükleniyor durumunu kapat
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
