import SwiftUI
import Foundation // Date, Calendar, DateFormatter için

// MARK: - Veri Yöneticisi

class DataStore: ObservableObject {
    
    let calendar = Calendar.current
    
    // ContentView'in takip edeceği yayınlanmış veri dizisi
    @Published var dataItems: [MyDataItem] = [
        MyDataItem(label: "Date", value: "Kg") // Başlık satırı
    ]
    
    init() {
        // DataStore oluşturulduğunda veriyi yükleyebiliriz
        addMoreData()
    }
    
    /**
     Hesaplama fonksiyonlarını kullanarak listeye 180 günlük veri ekler.
     */
    func addMoreData() {
        // Eğer veri zaten yüklü ise (başlık satırından fazlası varsa) tekrar yükleme.
        if dataItems.count > 1 { return }
        
        var newItems: [MyDataItem] = []
        var previousWeight: Double = 121.0
        
        @AppStorage("startDateString") var startDateString: String = ""
        @AppStorage("endDateString") var endDateString: String = ""
        
        print(startDateString)
        print(endDateString)
        
        var year: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: startDateString) {
                let year = Calendar.current.component(.year, from: date)
                return year
            }
            return nil
        }
        var month: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: startDateString) {
                let month = Calendar.current.component(.month, from: date)
                return month
            }
            return nil
        }
        var day: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: startDateString) {
                let day = Calendar.current.component(.day, from: date)
                return day
            }
            return nil
        }
        
        var endYear: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: endDateString) {
                let year = Calendar.current.component(.year, from: date)
                return year
            }
            return nil
        }
        var endMonth: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: endDateString) {
                let month = Calendar.current.component(.month, from: date)
                return month
            }
            return nil
        }
        var endDay: Int? {
            let formatter = ISO8601DateFormatter()
            if let date = formatter.date(from: endDateString) {
                let day = Calendar.current.component(.day, from: date)
                return day
            }
            return nil
        }
        
        var endComponents = DateComponents()
        endComponents.year = endYear
        endComponents.month = endMonth
        endComponents.day = endDay
        
        let endDate = calendar.date(from: endComponents)!
        
        // Başlangıç tarihi: Bugünün başlangıcı
        let startDate = calendar.startOfDay(for: Date())
        
        let days = calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        print("Gün farkı: \(days)")
        
        // Verileri 1. günden itibaren hesapla
        for i in 1...days {
            
            // Başlangıç tarihi 10 Ekim 2025
            let dateComponents = DateComponents(year: year, month: month, day: day)
            let calendar = Calendar.current

            if let startDate = calendar.date(from: dateComponents) {
                // i gün sonrası tarihi
                if let newDate = calendar.date(byAdding: .day, value: i, to: startDate) {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "MMM dd"
                    
                    let currentWeight = calculateExpression(a: Double(i))
                    
                    // Kilo farkını hesapla: Önceki kilo - Mevcut kilo
                    let weightDifference = (previousWeight - currentWeight).formatted(.number.precision(.fractionLength(2)))
                    
                    let formattedWeight = (currentWeight).formatted(.number.precision(.fractionLength(1)))
                    
                    let newItem = MyDataItem(
                        label: "\(formatter.string(from: newDate)) - \(i)",
                        value: formattedWeight + " ↓ " + weightDifference
                    )
                    newItems.append(newItem)
                    
                    // Mevcut kiloyu bir sonraki döngü için kaydet
                    previousWeight = currentWeight
                }
            }
        }
        
        // Tüm yeni öğeleri @Published ile tanımlanmış dataItems'a ekle
        // Bu değişiklik otomatik olarak ContentView'i günceller.
        dataItems.append(contentsOf: newItems)
    }
}
