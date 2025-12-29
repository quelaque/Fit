import SwiftUI
import Foundation

// MARK: - Global Hesaplamalar (ContentView'de Kalabilirler, çünkü bunlar basit ve statik)

let daysPassed = calculateDaysUntil() * (-1)
let calculatedWeight = calculateExpression(a: Double(daysPassed))

// MARK: - SwiftUI Görünümü

struct ContentView: View {
    
    @StateObject var dataStore = DataStore()
        
    var body: some View {
        NavigationView {
            List {
                // Başlık ve Kilo Bilgileri
                Section {
                    VStack(alignment: .leading, spacing: 5) {
                        Group {
                            Text("Day ")
                                .fontWeight(.regular) // Normal font ağırlığı
                            + Text("\(daysPassed)")
                                .fontWeight(.heavy) // Çok kalın font ağırlığı
                        }
                        .font(.system(size: 60)) // Font boyutunu her iki Text'e de uygula
                        .frame(maxWidth: .infinity, alignment: .center)
                        
                        Group {
                            Text("Weight ")
                                .fontWeight(.regular) // Normal font ağırlığı
                            + Text("\(calculatedWeight.formatted(.number.precision(.fractionLength(1))))")
                                .fontWeight(.heavy) // Çok kalın font ağırlığı
                            + Text(" kg")
                        }
                        .font(.system(size: 20)) // Font boyutunu her iki Text'e de uygula
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(.vertical, 10)
                    .listRowSeparator(.hidden)
                }
                
                // Veri listesi - Şimdi DataStore'dan geliyor
                ForEach(dataStore.dataItems) { item in
                    HStack {
                        Text(item.label)
                            .fontWeight(.medium)
                            .foregroundColor(.gray)
                        Spacer()
                        Text(item.value)
                            .fontWeight(.semibold)
                    }
                }
            }
            .toolbar {
                // Burada değişiklik yapıyoruz:
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    // Grafik işareti
                    NavigationLink(destination: GraphView()) { // GraphView'ın tanımlı olduğunu varsayıyoruz
                        Image(systemName: "chart.bar") // Veya "chart.pie.fill", "waveform.path.ecg" gibi başka bir ikon
                    }
                    
                    // Ayarlar işareti
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .navigationTitle("Be Healty!")
        }
    }
}

#Preview {
    ContentView()
}
