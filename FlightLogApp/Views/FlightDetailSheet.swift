import SwiftUI
import SwiftData

struct FlightDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var flight: FlightRecord
    let onFocusMap: () -> Void

    @State private var isSyncing = false
    @State private var feedbackMessage: String?
    @State private var feedbackIsError = false
    @State private var hapticSuccess = 0

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    VStack(spacing: 16) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(flight.originCode)
                                    .font(.system(size: 36, weight: .black, design: .monospaced))
                                Text(flight.originAirport?.name ?? flight.originCode)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(flight.depTime)
                                    .font(.title3.bold())
                                    .foregroundStyle(Color.skyAccent)
                                    .monospacedDigit()
                            }
                            Spacer()
                            VStack(spacing: 4) {
                                Text(flight.formattedDuration)
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.skyAccent)
                                Image(systemName: "airplane")
                                    .font(.title3)
                                    .foregroundStyle(.white)
                                Text("\(flight.distanceKm) km")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(flight.destCode)
                                    .font(.system(size: 36, weight: .black, design: .monospaced))
                                Text(flight.destAirport?.name ?? flight.destCode)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(flight.arrTime)
                                    .font(.title3.bold())
                                    .foregroundStyle(Color(red: 0.20, green: 0.83, blue: 0.60))
                                    .monospacedDigit()
                            }
                        }

                        if let alt = flight.liveAltitudeMeters, let spd = flight.liveSpeedKmh {
                            HStack {
                                Label("\(Int(alt)) m", systemImage: "arrow.up.to.line")
                                Spacer()
                                Label("\(Int(spd)) km/h", systemImage: "speedometer")
                            }
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(Color.skyAccent)
                            .padding(.top, 2)
                        }
                    }
                    .padding(18)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    // 双主操作：同步实时 API + 推送到灵动岛
                    HStack(spacing: 10) {
                        Button {
                            syncFromAPI()
                        } label: {
                            HStack(spacing: 6) {
                                if isSyncing {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "antenna.radiowaves.left.and.right")
                                }
                                Text(isSyncing ? "同步中..." : "同步实时动态")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(FlightyCardButtonStyle())
                        .disabled(isSyncing)

                        Button {
                            let ok = FlightLiveActivityManager.shared.startOrUpdate(for: flight)
                            hapticSuccess += 1
                            feedbackIsError = !ok
                            feedbackMessage = ok ? "已推送到灵动岛与锁屏实时活动" : "请在真机设置中开启「实时活动」权限"
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "platter.filled.top.iphone")
                                Text("开启灵动岛")
                                    .font(.subheadline.weight(.semibold))
                            }
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.skyAccent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(FlightyCardButtonStyle())
                    }

                    if let msg = feedbackMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(feedbackIsError ? .red : Color.skyAccent)
                    }

                    // 快捷切换状态
                    VStack(alignment: .leading, spacing: 10) {
                        Text("手动覆盖状态")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(FlightStatus.allCases) { st in
                                    Button {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                            flight.status = st
                                            if st == .inflight && flight.progress < 0.05 { flight.progress = 0.5 }
                                            if st == .landed { flight.progress = 1.0 }
                                            hapticSuccess += 1
                                        }
                                    } label: {
                                        Text(st.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(flight.status == st ? .black : .white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(
                                                flight.status == st ? st.accentColor : Color.white.opacity(0.08),
                                                in: Capsule()
                                            )
                                    }
                                }
                            }
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        infoTile("航站楼 / 登机口", "\(flight.terminal.isEmpty ? "--" : flight.terminal) / \(flight.gate.isEmpty ? "--" : flight.gate)")
                        infoTile("座位 / 舱位", "\(flight.seat.isEmpty ? "--" : flight.seat) · \(flight.cabin)")
                        infoTile("机型 / 注册号", "\(flight.aircraft.isEmpty ? "--" : flight.aircraft) \(flight.registration)")
                        infoTile("订座代码 (PNR)", flight.pnr.isEmpty ? "--" : flight.pnr)
                    }

                    if !flight.notes.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("飞行备注")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(flight.notes)
                                .font(.subheadline)
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Button(role: .destructive) {
                        modelContext.delete(flight)
                        dismiss()
                    } label: {
                        Label("删除该航班", systemImage: "trash")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding(18)
            }
            .navigationTitle("\(flight.flightNumber) · \(flight.airline)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("聚焦地球") {
                        onFocusMap()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sensoryFeedback(.success, trigger: hapticSuccess)
        }
    }

    private func syncFromAPI() {
        isSyncing = true
        feedbackMessage = nil
        Task {
            do {
                let snap = try await FlightAPIService.shared.fetchLiveFlight(flightNumber: flight.flightNumber, dateString: flight.dateString)
                await MainActor.run {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        flight.applyLiveSnapshot(snap)
                    }
                    _ = FlightLiveActivityManager.shared.startOrUpdate(for: flight)
                    hapticSuccess += 1
                    feedbackIsError = false
                    feedbackMessage = "已同步最新动态：\(snap.status.title)"
                    isSyncing = false
                }
            } catch {
                await MainActor.run {
                    feedbackIsError = true
                    feedbackMessage = error.localizedDescription
                    isSyncing = false
                }
            }
        }
    }

    private func infoTile(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.subheadline, design: .monospaced, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
