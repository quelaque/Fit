import SwiftUI
import Foundation

// MARK: - Veri Yöneticisi

class DataStore: ObservableObject {

    @Published var plan = WeightPlan.current
    @Published var rows: [PlanRow] = []

    init() { reload() }

    /// Ayarlar değiştiğinde planı ve günlük listeyi yeniden hesaplar.
    func reload() {
        plan = WeightPlan.current
        let today = plan.today
        rows = (0...plan.totalDays).map { t in
            PlanRow(id: t,
                    date: plan.date(forDay: t),
                    weight: plan.weight(atDay: Double(t)),
                    drop: plan.drop(atDay: t),
                    isToday: t == today)
        }
    }
}
