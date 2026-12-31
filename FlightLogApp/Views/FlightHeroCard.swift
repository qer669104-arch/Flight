import SwiftUI

struct FlightHeroCard: View {
    @Bindable var flight: FlightRecord
    let onTapDetail: () -> Void

    private let phases = ["值机", "安检", "登机", "起飞", "巡航", "降落"]

    private var effectiveProgress: Double {
        switch flight.status {
        case .inflight: return max(0.06, min(0.96, flight.progress))
        case .boarding: return 0.12
        case .landed:   return 1.0
        default:        return 0.04
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(flight.status.accentColor)
                        .frame(width: 7, height: 7)
                    Text(flight.status.title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(flight.status.accentColor)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(flight.status.accentColor.opacity(0.16), in: Capsule())

                Text(flight.flightNumber)
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(.white)

                Text(flight.aircraft)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Button(action: onTapDetail) {
                    Text("登机牌")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.skyAccent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.08), in: Capsule())
                }
            }

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(flight.originCode)
                        .font(.system(size: 32, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                    Text(flight.depTime)
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.skyAccent)
                        .monospacedDigit()
                }

                VStack(spacing: 8) {
                    HStack {
                        Text("\(flight.distanceKm) km")
                        Spacer()
                        Text(flight.status == .inflight ? "剩余 \(flight.formattedRemaining)" : flight.formattedDuration)
                            .foregroundStyle(Color.skyAccent)
                            .contentTransition(.numericText())
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()

                    GeometryReader { geo in
                        let width = geo.size.width
                        let fillW = max(12, width * effectiveProgress)
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.white.opacity(0.12))
                                .frame(height: 6)
                            Capsule()
                                .fill(LinearGradient(colors: [Color.skyAccent, Color(red: 0.20, green: 0.83, blue: 0.60)], startPoint: .leading, endPoint: .trailing))
                                .frame(width: fillW, height: 6)
                            Image(systemName: "airplane")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Color(red: 0.06, green: 0.09, blue: 0.16), in: Circle())
                                .overlay(Circle().stroke(Color.skyAccent, lineWidth: 1.5))
                                .offset(x: max(0, min(width - 22, fillW - 11)))
                        }
                        .animation(.spring(response: 0.42, dampingFraction: 0.8), value: effectiveProgress)
                    }
                    .frame(height: 22)
                }

                VStack(alignment: .trailing, spacing: 2) {
                    Text(flight.destCode)
                        .font(.system(size: 32, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                    Text(flight.arrTime)
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color(red: 0.20, green: 0.83, blue: 0.60))
                        .monospacedDigit()
                }
            }

            HStack(spacing: 8) {
                telemetryCell(title: "航站楼", value: flight.terminal.isEmpty ? "--" : flight.terminal, color: .white)
                telemetryCell(title: "登机口", value: flight.gate.isEmpty ? "--" : flight.gate, color: .amberGlow)
                telemetryCell(title: "行李", value: flight.baggage.isEmpty ? "--" : flight.baggage, color: .white)
                telemetryCell(title: "座位", value: flight.seat.isEmpty ? "--" : flight.seat, color: .skyAccent)
            }

            HStack(spacing: 4) {
                ForEach(Array(phases.enumerated()), id: \.offset) { idx, label in
                    let isDone = idx <= flight.status.phaseIndex
                    let isActive = idx == flight.status.phaseIndex
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isActive ? Color.skyAccent : (isDone ? Color(red: 0.20, green: 0.83, blue: 0.60) : Color.white.opacity(0.2)))
                            .frame(width: isActive ? 7 : 5, height: isActive ? 7 : 5)
                        Text(label)
                            .font(.system(size: 10, weight: isActive ? .bold : .medium))
                            .foregroundStyle(isActive ? Color.skyAccent : (isDone ? .white : .secondary))
                    }
                    if idx < phases.count - 1 {
                        Rectangle()
                            .fill(idx < flight.status.phaseIndex ? Color(red: 0.20, green: 0.83, blue: 0.60).opacity(0.5) : Color.white.opacity(0.12))
                            .frame(height: 1)
                    }
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.skyAccent.opacity(0.18), Color.white.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.skyAccent.opacity(0.32), lineWidth: 1)
        )
        .onTapGesture(perform: onTapDetail)
    }

    private func telemetryCell(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.subheadline, design: .monospaced, weight: .bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
