import Foundation
import SwiftUI

// MARK: - Target Curve
//
// There are three curve shapes, chosen by the plan option. All go from the start
// weight (t = 0) to the target weight (t = N); they differ in how much is lost early:
//
//   balanced → straight line: the same drop every day.
//   fast     → g(t) = L + A·e^(−K·t), K·N = 0.758: more early, a bit less later
//              (e.g. weekly drop slows from ~1.3 kg to ~0.7 kg).
//   super    → same formula, K·N = 3: most of the loss (≈66% in the first third) comes early.

enum PlanOption: String {
    case balanced, fast, `super`

    /// The K·N value. 0 → straight line; larger values front-load the loss.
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

    /// Today's plan day (start = 0), clamped to the plan range.
    var today: Int { min(max(day(for: Date()), 0), totalDays) }

    func day(for date: Date) -> Int {
        Self.days(from: startDate, to: date)
    }

    func date(forDay t: Int) -> Date {
        Self.calendar.date(byAdding: .day, value: t, to: startDate) ?? startDate
    }

    /// Target weight on day t.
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

    /// Drop (kg) on day t compared with the previous day.
    func drop(atDay t: Int) -> Double {
        t <= 0 ? 0 : weight(atDay: Double(t - 1)) - weight(atDay: Double(t))
    }

    private static func days(from a: Date, to b: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }

    /// The plan saved in settings (AppStorage); falls back to sensible defaults.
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

// MARK: - Data Structure

struct PlanRow: Identifiable {
    let id: Int          // plan day
    let date: Date
    let weight: Double
    let drop: Double
    let isToday: Bool
}

// MARK: - Shortcuts

/// Days passed from the start to today.
func calculateDaysPassed() -> Int {
    WeightPlan.current.today
}

/// Target weight on day a (based on the saved plan).
func calculateExpression(a: Double) -> Double {
    WeightPlan.current.weight(atDay: a)
}
