import Foundation
import SwiftUI

// MARK: - Hedef Eğrisi
//
// Plan seçimine göre üç eğri şekli vardır. Hepsi başlangıç kilosundan (t = 0)
// hedef kiloya (t = N) iner; fark, kilonun ne kadarının erken verildiğidir:
//
//   balanced → düz çizgi: her gün aynı düşüş.
//   fast     → g(t) = L + A·e^(−K·t), K·N = 0.758: önce fazla, sonra biraz daha az
//              (haftalık yaklaşık 1,3 kg → 0,7 kg).
//   super    → aynı formül, K·N = 3: kilonun çoğu (≈%66'ü ilk üçte birde) ilk zamanlarda verilir.

enum PlanOption: String {
    case balanced, fast, `super`

    /// K·N değeri. 0 → düz çizgi, büyüdükçe düşüş öne kayar.
    var shape: Double {
        switch self {
        case .balanced: return 0
        case .fast: return 0.758
        case .super: return 3.0
        }
    }
}

struct WeightPlan {
    let startDate: Date
    let endDate: Date
    let startWeight: Double
    let endWeight: Double
    var option: PlanOption = .balanced

    private static let calendar = Calendar.current

    var totalDays: Int { max(1, Self.days(from: startDate, to: endDate)) }

    /// Bugünün plan günü (başlangıç = 0). Plan dışına taşmaz.
    var today: Int { min(max(day(for: Date()), 0), totalDays) }

    func day(for date: Date) -> Int {
        Self.days(from: startDate, to: date)
    }

    func date(forDay t: Int) -> Date {
        Self.calendar.date(byAdding: .day, value: t, to: startDate) ?? startDate
    }

    /// t. günün hedef kilosu.
    func weight(atDay t: Double) -> Double {
        let n = Double(totalDays)
        let t = min(max(t, 0), n)
        let s = option.shape
        if s < 1e-9 {
            return startWeight + (endWeight - startWeight) * (t / n)
        }
        let k = s / n
        let a = (startWeight - endWeight) / (1 - exp(-s))
        let l = startWeight - a
        return l + a * exp(-k * t)
    }

    /// t. günde bir önceki güne göre düşüş (kg).
    func drop(atDay t: Int) -> Double {
        t <= 0 ? 0 : weight(atDay: Double(t - 1)) - weight(atDay: Double(t))
    }

    private static func days(from a: Date, to b: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }

    /// Ayarlarda (AppStorage) kayıtlı plan. Kayıt yoksa makul varsayılanlar kullanılır.
    static var current: WeightPlan {
        let defaults = UserDefaults.standard
        let iso = ISO8601DateFormatter()
        let today = calendar.startOfDay(for: Date())

        let start = iso.date(from: defaults.string(forKey: "startDateString") ?? "") ?? today
        let end = iso.date(from: defaults.string(forKey: "endDateString") ?? "")
            ?? calendar.date(byAdding: .day, value: 60, to: start)!

        let startWeight = defaults.object(forKey: "startWeight") as? Double ?? 100
        let endWeight = defaults.object(forKey: "endWeight") as? Double ?? 75

        return WeightPlan(startDate: calendar.startOfDay(for: start),
                          endDate: calendar.startOfDay(for: end),
                          startWeight: startWeight,
                          endWeight: endWeight,
                          option: PlanOption(rawValue: defaults.string(forKey: "selectedOption") ?? "") ?? .balanced)
    }
}

// MARK: - Veri Yapısı

struct PlanRow: Identifiable {
    let id: Int          // plan günü
    let date: Date
    let weight: Double
    let drop: Double
    let isToday: Bool
}

// MARK: - Kısayollar

/// Başlangıçtan bugüne geçen gün sayısı.
func calculateDaysPassed() -> Int {
    WeightPlan.current.today
}

/// a. günün hedef kilosu (kayıtlı plana göre).
func calculateExpression(a: Double) -> Double {
    WeightPlan.current.weight(atDay: a)
}
