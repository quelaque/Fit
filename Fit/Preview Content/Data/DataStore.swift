import SwiftUI
import Foundation

// MARK: - Data Store

class DataStore: ObservableObject {

    @Published var plan = WeightPlan.current
    @Published var rows: [PlanRow] = []

    init() { reload() }

    /// Recomputes the plan and daily list when settings change.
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
