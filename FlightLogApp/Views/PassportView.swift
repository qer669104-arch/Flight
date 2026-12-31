import SwiftUI

struct PassportView: View {
    let flights: [FlightRecord]
    let onSelectAirport: (Airport) -> Void

    @State private var selectedYear: String = "全部"

    private var availableYears: [String] {
        let ys = Set(flights.map(\.yearString).filter { !$0.isEmpty })
        return ["全部"] + ys.sorted(by: >)
    }

    private var filtered: [FlightRecord] {
        selectedYear == "全部" ? flights : flights.filter { $0.yearString == selectedYear }
    }

    private var totalKm: Int { filtered.reduce(0) { $0 + $1.distanceKm } }
    private var totalMinutes: Int { filtered.reduce(0) { $0 + $1.durationMinutes } }
    private var uniqueAirportCounts: [(Airport, Int)] {
        var counts: [String: Int] = [:]
        for f in filtered {
            counts[f.originCode, default: 0] += 1
            counts[f.destCode, default: 0] += 1
        }
        return counts
            .compactMap { code, c in AirportDirectory.byCode[code].map { ($0, c) } }
            .sorted { $0.1 > $1.1 }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(availableYears, id: \.self) { year in
                            Button {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                    selectedYear = year
                                }
                            } label: {
                                Text(year == "全部" ? "全部年份" : "\(year) 年")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(selectedYear == year ? .black : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedYear == year ? Color.skyAccent : Color.white.opacity(0.08), in: Capsule())
                            }
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    statCard("总航段", "\(filtered.count)", "次飞行", .white)
                    statCard("总里程", "\(totalKm.formatted()) km", String(format: "绕地球 %.2f 圈", Double(totalKm) / 40075.0), .skyAccent)
                    statCard("飞行时长", String(format: "%.1f h", Double(totalMinutes) / 60.0), String(format: "约 %.1f 天在空中", Double(totalMinutes) / 1440.0), Color(red: 0.20, green: 0.83, blue: 0.60))
                    statCard("打卡机场", "\(uniqueAirportCounts.count)", "个不同枢纽", .amberGlow)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("已打卡机场印章（点击定位地球）")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], spacing: 8) {
                        ForEach(uniqueAirportCounts, id: \.0.code) { airport, count in
                            Button {
                                onSelectAirport(airport)
                            } label: {
                                HStack(spacing: 6) {
                                    Text(airport.code)
                                        .font(.system(.subheadline, design: .monospaced, weight: .bold))
                                        .foregroundStyle(Color.skyAccent)
                                    Text(airport.city)
                                        .font(.caption2)
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Spacer(minLength: 0)
                                    Text("\(count)")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(Color.skyAccent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                        .foregroundStyle(Color.skyAccent.opacity(0.35))
                                )
                            }
                            .buttonStyle(FlightyCardButtonStyle())
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
        }
    }

    private func statCard(_ title: String, _ value: String, _ sub: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .monospacedDigit()
            Text(sub)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.8)
        )
    }
}
