import Charts
import FitUpCore
import SwiftUI

struct ProgressTab: View {
    @Environment(GameStore.self) private var store
    @State private var addingWeight = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    xpCard
                    bodyCard
                    weightCard
                    badgeCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .arenaBackground()
            .navigationTitle("Progress")
        }
        .sheet(isPresented: $addingWeight) { WeightSheet() }
    }

    private func date(_ day: DayKey) -> Date { day.date(calendar: store.calendar) }

    private func title(_ text: String) -> some View {
        Text(text).font(.headline).accessibilityAddTraits(.isHeader)
    }

    private func empty(_ text: String) -> some View {
        Text(text).font(.subheadline).foregroundStyle(.secondary)
    }

    private var xpCard: some View {
        let days = (0..<14).reversed().map { store.today.adding(-$0, calendar: store.calendar) }
        let total = days.reduce(0) { $0 + store.state.xp(on: $1) }
        return VStack(alignment: .leading, spacing: 12) {
            title("XP, last 14 days")
            Text("\(total) XP").font(.title2.bold())
            Chart(days, id: \.self) { day in
                BarMark(x: .value("Day", date(day), unit: .day), y: .value("XP", store.state.xp(on: day)))
                    .foregroundStyle(Color.accentColor)
                    .cornerRadius(4)
            }
            .chartYScale(domain: 0...max(100, days.map { store.state.xp(on: $0) }.max() ?? 0))
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 4)) { _ in
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                }
            }
            .frame(height: 160)
        }
        .cardStyle()
    }

    private struct PainPoint: Identifiable {
        let area: String
        let day: Date
        let value: Int
        var id: String { "\(area)\(day.timeIntervalSince1970)" }
    }

    private var bodyCard: some View {
        let points = store.state.bodyLogs.suffix(30).flatMap { log in
            [PainPoint(area: "Neck", day: date(log.day), value: log.neck),
             PainPoint(area: "Shoulders", day: date(log.day), value: log.shoulders),
             PainPoint(area: "Back", day: date(log.day), value: log.back)]
        }
        return VStack(alignment: .leading, spacing: 12) {
            title("Pain trend")
            if points.isEmpty {
                empty("Do a body check-in to start the trend.")
            } else {
                Chart(points) { point in
                    LineMark(x: .value("Day", point.day, unit: .day), y: .value("Pain", point.value))
                        .foregroundStyle(by: .value("Area", point.area))
                    PointMark(x: .value("Day", point.day, unit: .day), y: .value("Pain", point.value))
                        .foregroundStyle(by: .value("Area", point.area))
                        .symbol(by: .value("Area", point.area))
                }
                .chartForegroundStyleScale(["Neck": Color.sky, "Shoulders": Color.ember, "Back": Color.violet])
                .chartYScale(domain: 0...10)
                .chartXAxis { dayAxis }
                .frame(height: 200)
                empty("Lower is better.")
            }
        }
        .cardStyle()
    }

    private var dayAxis: some AxisContent {
        AxisMarks(values: .automatic(desiredCount: 4)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.month(.abbreviated).day())
        }
    }

    private var weightCard: some View {
        let logs = Array(store.state.weightLogs.suffix(30))
        let values = logs.map(\.kilograms)
        return VStack(alignment: .leading, spacing: 12) {
            title("Weight")
            if let latest = logs.last, let low = values.min(), let high = values.max() {
                Text("\(latest.kilograms, format: .number.precision(.fractionLength(0...1))) kg").font(.title2.bold())
                Chart(logs, id: \.day) { log in
                    LineMark(x: .value("Day", date(log.day), unit: .day), y: .value("Kilograms", log.kilograms))
                    PointMark(x: .value("Day", date(log.day), unit: .day), y: .value("Kilograms", log.kilograms))
                }
                .foregroundStyle(Color.accentColor)
                .chartYScale(domain: (low - 2)...(high + 2))
                .chartXAxis { dayAxis }
                .frame(height: 160)
            } else {
                empty("Once a week is plenty. Same time, before eating.")
            }
            Button("Add weight", systemImage: "plus") { addingWeight = true }
                .font(.headline)
                .frame(minHeight: 44)
        }
        .cardStyle()
    }

    private var badgeCard: some View {
        let badges = store.state.badges
        return VStack(alignment: .leading, spacing: 12) {
            title("Badges, \(badges.count { $0.earned }) of \(badges.count)")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), alignment: .top)], spacing: 16) {
                ForEach(badges) { badge in
                    VStack(spacing: 6) {
                        Image(systemName: badge.earned ? badge.symbol : "lock.fill")
                            .font(.title2)
                            .foregroundStyle(badge.earned ? Color.onAccent : Color.secondary)
                            .frame(width: 56, height: 56)
                            .background(badge.earned ? Color.accentColor : Color.track, in: .circle)
                        Text(badge.title).font(.subheadline.bold())
                        Text(badge.detail).font(.caption).foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(badge.title), \(badge.earned ? "earned" : "locked")")
                    .accessibilityHint(badge.detail)
                }
            }
        }
        .cardStyle()
    }
}
