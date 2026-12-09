import SwiftUI
import Foundation

// MARK: - SwiftUI Görünümü

struct ContentView: View {

    @StateObject var dataStore = DataStore()

    private var plan: WeightPlan { dataStore.plan }
    private var todayWeight: Double { plan.weight(atDay: Double(plan.today)) }
    private var progress: Double { Double(plan.today) / Double(plan.totalDays) }
    private var remaining: Double { max(todayWeight - plan.endWeight, 0) }

    var body: some View {
        NavigationView {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        heroCard
                        statsRow
                        planList
                    }
                    .padding()
                }
                .background(Color(.systemGroupedBackground))
                .onAppear {
                    dataStore.reload()
                    DispatchQueue.main.async {
                        proxy.scrollTo(plan.today, anchor: .center)
                    }
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    NavigationLink(destination: GraphView()) {
                        Image(systemName: "chart.xyaxis.line")
                    }
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .navigationTitle("Be Healthy!")
        }
    }

    // MARK: Bugünkü hedef

    private var heroCard: some View {
        VStack(spacing: 6) {
            Text("Gün \(plan.today) / \(plan.totalDays)")
                .font(.subheadline.weight(.medium))
                .foregroundColor(.white.opacity(0.85))

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(todayWeight.formatted(.number.precision(.fractionLength(1))))
                    .font(.system(size: 72, weight: .heavy, design: .rounded))
                Text("kg")
                    .font(.title3.weight(.medium))
            }
            .foregroundColor(.white)

            Text("Bugünkü hedef")
                .font(.footnote)
                .foregroundColor(.white.opacity(0.85))

            ProgressView(value: progress)
                .tint(.white)
                .padding(.top, 10)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(
            LinearGradient(colors: [.accentColor, .accentColor.opacity(0.6)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .accentColor.opacity(0.3), radius: 12, y: 6)
    }

    // MARK: Özet kutuları

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(title: "Başlangıç", value: plan.startWeight, color: .gray)
            statCard(title: "Kalan", value: remaining, color: .orange)
            statCard(title: "Hedef", value: plan.endWeight, color: .green)
        }
    }

    private func statCard(title: String, value: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value.formatted(.number.precision(.fractionLength(1))))
                .font(.title3.weight(.bold))
                .foregroundColor(color)
            Text("kg").font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Günlük liste

    private var planList: some View {
        LazyVStack(spacing: 0) {
            ForEach(dataStore.rows) { row in
                HStack {
                    Text(row.date.formatted(.dateTime.day().month(.abbreviated)))
                        .fontWeight(row.isToday ? .bold : .medium)
                    Text("· \(row.id)")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(row.weight.formatted(.number.precision(.fractionLength(1))))
                        .fontWeight(.semibold)
                    Text("↓ " + row.drop.formatted(.number.precision(.fractionLength(2))))
                        .font(.caption)
                        .foregroundColor(.green)
                        .frame(width: 62, alignment: .trailing)
                        .opacity(row.id == 0 ? 0 : 1)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(row.isToday ? Color.accentColor.opacity(0.15) : Color.clear)
                .opacity(row.id < plan.today ? 0.5 : 1)
                .id(row.id)
                Divider().padding(.leading, 14)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

#Preview {
    ContentView()
}
