import SwiftUI
import SwiftData
import MapKit

enum SheetTab: String, CaseIterable {
    case flights = "行程"
    case passport = "护照"
}

struct FlightyCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct RootMapSheetView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FlightRecord.dateString, order: .reverse) private var flights: [FlightRecord]

    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: 18.0, longitude: 120.0), distance: 12_500_000, heading: 0, pitch: 25)
    )
    @State private var sheetDetent: PresentationDetent = .medium
    @State private var activeTab: SheetTab = .flights
    @State private var showUpcomingOnly = true
    @State private var selectedFlight: FlightRecord?
    @State private var showAddSheet = false
    @State private var showSettingsSheet = false
    @State private var hapticTrigger = 0

    private var activeHeroFlight: FlightRecord? {
        let upcoming = flights.filter(\.isUpcoming).sorted { ($0.dateString + $0.depTime) < ($1.dateString + $1.depTime) }
        return upcoming.first(where: { $0.status == .inflight })
            ?? upcoming.first(where: { $0.status == .boarding })
            ?? upcoming.first
    }

    private var displayedFlights: [FlightRecord] {
        let filtered = showUpcomingOnly ? flights.filter(\.isUpcoming) : flights.filter { !$0.isUpcoming }
        return filtered.sorted { a, b in
            showUpcomingOnly ? (a.dateString + a.depTime) < (b.dateString + b.depTime)
                             : (a.dateString + a.depTime) > (b.dateString + b.depTime)
        }
    }

    private var uniqueAirports: [Airport] {
        let codes = Set(flights.flatMap { [$0.originCode, $0.destCode] })
        return codes.compactMap { AirportDirectory.byCode[$0] }
    }

    var body: some View {
        ZStack(alignment: .top) {
            // 1. Flighty 全屏 3D 真实地球 + 大圆航线 + 实时飞机 GPS 坐标点
            Map(position: $cameraPosition) {
                ForEach(flights) { flight in
                    if let o = flight.originAirport, let d = flight.destAirport {
                        let isFocused = selectedFlight?.id == flight.id || (selectedFlight == nil && activeHeroFlight?.id == flight.id)
                        let arcCoords = AirportDirectory.greatCircleCoordinates(from: o.coordinate, to: d.coordinate)
                        MapPolyline(coordinates: arcCoords)
                            .stroke(
                                flight.isUpcoming ? Color(red: 0.20, green: 0.83, blue: 0.60) : Color(red: 0.22, green: 0.74, blue: 0.97),
                                style: StrokeStyle(lineWidth: isFocused ? 3.5 : 1.8, lineCap: .round, dash: flight.isUpcoming ? [] : [5, 3])
                            )
                    }

                    // 若实时 API 返回了 GPS 坐标，在地球上渲染真实朝向的飞机图标
                    if let liveCoord = flight.liveCoordinate, flight.status == .inflight {
                        Annotation(flight.flightNumber, coordinate: liveCoord) {
                            Image(systemName: "airplane")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .rotationEffect(.degrees((flight.liveHeading ?? 45) - 90))
                                .padding(7)
                                .background(Color.skyAccent, in: Circle())
                                .shadow(color: Color.skyAccent.opacity(0.65), radius: 8)
                        }
                    }
                }

                ForEach(uniqueAirports) { airport in
                    Annotation(airport.code, coordinate: airport.coordinate) {
                        VStack(spacing: 2) {
                            ZStack {
                                Circle()
                                    .fill(Color.amberGlow.opacity(0.28))
                                    .frame(width: 18, height: 18)
                                Circle()
                                    .fill(Color.amberGlow)
                                    .frame(width: 8, height: 8)
                                    .overlay(Circle().stroke(Color.black, lineWidth: 1.2))
                            }
                            Text(airport.code)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                    }
                }
            }
            .mapStyle(.imagery(elevation: .realistic))
            .ignoresSafeArea()

            // 2. 顶部悬浮控制胶囊
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "airplane.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.skyAccent)
                    Text("FlightLog")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.8))

                Spacer()

                Button {
                    hapticTrigger += 1
                    showSettingsSheet = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.8))
                }

                Button {
                    hapticTrigger += 1
                    resetGlobeCamera()
                } label: {
                    Image(systemName: "globe.asia.australia.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.ultraThinMaterial, in: Circle())
                        .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 0.8))
                }

                Button {
                    hapticTrigger += 1
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.body.weight(.bold))
                        .foregroundStyle(.black)
                        .frame(width: 38, height: 38)
                        .background(Color.skyAccent, in: Circle())
                        .shadow(color: Color.skyAccent.opacity(0.45), radius: 8, y: 3)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: hapticTrigger)
        .onAppear {
            seedSamplesIfEmpty()
            if let hero = activeHeroFlight {
                focusCamera(on: hero, animated: false)
            }
        }
        // 3. Flighty 核心交互：持久化多档位可拖拽底栏
        .sheet(isPresented: .constant(true)) {
            sheetBody
                .presentationDetents([.height(155), .medium, .large], selection: $sheetDetent)
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
                .presentationBackground(.ultraThinMaterial)
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                .interactiveDismissDisabled(true)
                .sheet(isPresented: $showAddSheet) {
                    AddFlightSheet()
                }
                .sheet(isPresented: $showSettingsSheet) {
                    SettingsSheet()
                }
                .sheet(item: $selectedFlight) { flight in
                    FlightDetailSheet(flight: flight) {
                        focusCamera(on: flight, animated: true)
                    }
                    .presentationDetents([.medium, .large])
                    .presentationCornerRadius(28)
                    .presentationBackground(.ultraThinMaterial)
                }
        }
    }

    @ViewBuilder
    private var sheetBody: some View {
        VStack(spacing: 14) {
            HStack {
                Picker("视图", selection: $activeTab.animation(.spring(response: 0.35, dampingFraction: 0.82))) {
                    ForEach(SheetTab.allCases, id: \.self) { tab in
                        Text(tab.rawValue).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 170)

                Spacer()

                if activeTab == .flights {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                            showUpcomingOnly.toggle()
                            hapticTrigger += 1
                        }
                    } label: {
                        Text(showUpcomingOnly ? "即将起飞" : "历史航班")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.skyAccent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.skyAccent.opacity(0.14), in: Capsule())
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)

            if activeTab == .flights {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        if let hero = activeHeroFlight, showUpcomingOnly {
                            FlightHeroCard(flight: hero) {
                                hapticTrigger += 1
                                selectedFlight = hero
                                focusCamera(on: hero, animated: true)
                            }
                        }

                        if displayedFlights.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "airplane")
                                    .font(.title2)
                                    .foregroundStyle(.secondary)
                                Text(showUpcomingOnly ? "暂无即将起飞的航班" : "暂无历史航班记录")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 32)
                        } else {
                            ForEach(displayedFlights) { flight in
                                Button {
                                    hapticTrigger += 1
                                    selectedFlight = flight
                                    focusCamera(on: flight, animated: true)
                                } label: {
                                    FlightRowCard(flight: flight)
                                }
                                .buttonStyle(FlightyCardButtonStyle())
                            }
                        }

                        if flights.contains(where: \.isSample) {
                            Button(role: .destructive) {
                                clearSampleFlights()
                            } label: {
                                Text("清空示例航班，开始记录我的真实行程")
                                    .font(.caption.weight(.medium))
                                    .padding(.vertical, 8)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await refreshActiveFlights()
                }
            } else {
                PassportView(flights: flights) { airport in
                    hapticTrigger += 1
                    withAnimation(.spring(duration: 0.85, bounce: 0.12)) {
                        cameraPosition = .camera(
                            MapCamera(centerCoordinate: airport.coordinate, distance: 3_200_000, heading: 0, pitch: 25)
                        )
                    }
                }
            }
        }
    }

    private func refreshActiveFlights() async {
        for f in flights where f.isUpcoming {
            if let snap = try? await FlightAPIService.shared.fetchLiveFlight(flightNumber: f.flightNumber, dateString: f.dateString) {
                await MainActor.run {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        f.applyLiveSnapshot(snap)
                    }
                    _ = FlightLiveActivityManager.shared.startOrUpdate(for: f)
                }
            }
        }
    }

    private func focusCamera(on flight: FlightRecord, animated: Bool) {
        if let liveCoord = flight.liveCoordinate, flight.status == .inflight {
            let target = MapCameraPosition.camera(
                MapCamera(centerCoordinate: liveCoord, distance: 3_500_000, heading: 0, pitch: 30)
            )
            if animated {
                withAnimation(.spring(duration: 0.9, bounce: 0.12)) { cameraPosition = target }
            } else {
                cameraPosition = target
            }
            return
        }
        guard let o = flight.originAirport, let d = flight.destAirport else { return }
        let mid = AirportDirectory.midpoint(from: o, to: d)
        let distKm = Double(max(800, flight.distanceKm))
        let altitude = min(18_000_000, max(2_800_000, distKm * 2200))
        let target = MapCameraPosition.camera(
            MapCamera(centerCoordinate: mid, distance: altitude, heading: 0, pitch: 28)
        )
        if animated {
            withAnimation(.spring(duration: 0.9, bounce: 0.12)) { cameraPosition = target }
        } else {
            cameraPosition = target
        }
    }

    private func resetGlobeCamera() {
        withAnimation(.spring(duration: 0.9, bounce: 0.12)) {
            cameraPosition = .camera(
                MapCamera(centerCoordinate: CLLocationCoordinate2D(latitude: 18.0, longitude: 112.0), distance: 15_500_000, heading: 0, pitch: 15)
            )
        }
    }

    private func seedSamplesIfEmpty() {
        guard flights.isEmpty else { return }
        for sample in FlightRecord.sampleFlights() {
            modelContext.insert(sample)
        }
    }

    private func clearSampleFlights() {
        hapticTrigger += 1
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            for f in flights where f.isSample {
                modelContext.delete(f)
            }
        }
    }
}

struct FlightRowCard: View {
    let flight: FlightRecord

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(flight.flightNumber)
                    .font(.system(.subheadline, design: .monospaced, weight: .bold))
                    .foregroundStyle(.white)
                Text(flight.airline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 5) {
                    Circle()
                        .fill(flight.status.accentColor)
                        .frame(width: 6, height: 6)
                    Text(flight.status.title)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(flight.status.accentColor)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(flight.status.accentColor.opacity(0.15), in: Capsule())
            }

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(flight.originCode)
                        .font(.system(size: 24, weight: .heavy, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("\(flight.originAirport?.city ?? "") · \(flight.depTime)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer()

                VStack(spacing: 4) {
                    Text("\(flight.formattedDuration) · \(flight.distanceKm) km")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    HStack(spacing: 6) {
                        Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1)
                        Image(systemName: "airplane")
                            .font(.caption2)
                            .foregroundStyle(Color.skyAccent)
                        Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1)
                    }
                    .frame(width: 96)
                    Text(flight.dateString)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(flight.destCode)
                        .font(.system(size: 24, weight: .heavy, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("\(flight.arrTime) · \(flight.destAirport?.city ?? "")")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 0.8)
        )
    }
}

extension Color {
    static let skyAccent = Color(red: 0.22, green: 0.74, blue: 0.97)
    static let amberGlow = Color(red: 0.98, green: 0.75, blue: 0.14)
}
