import Foundation
import SwiftUI

// MARK: - Veri Yapısı

struct MyDataItem: Identifiable {
    let id = UUID()
    let label: String
    let value: String
}

// MARK: - Fonksiyonlar

func calculateDaysUntil() -> Int {
    let calendar = Calendar.current
    
    @AppStorage("startDateString") var startDateString: String = ""
    
    print(startDateString)
    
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
    
    var components = DateComponents()
    components.year = year
    components.month = month
    components.day = day
    
    guard let endDate = calendar.date(from: components) else {
        return 0
    }
    
    // Başlangıç tarihi: Bugünün başlangıcı
    let startDate = calendar.startOfDay(for: Date())
    
    let days = calendar.dateComponents([.day], from: startDate, to: endDate).day
    
    // Negatif döndürme işlemi, daysLeft değişkeninde yapılmalıdır.
    return days ?? 0
}

/**
 Belirtilen 'a' değişkenine göre matematiksel bir ifadeyi hesaplar.
 */
func calculateExpression(a: Double) -> Double {
    let x = 53370.93
    let y = 402.35
    let z = -11.65
    return x / (a + y) + z
}
