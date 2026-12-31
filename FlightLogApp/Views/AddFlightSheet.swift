import SwiftUI
import SwiftData

struct AddFlightSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var flightNumber = ""
    @State private var airline = ""
    @State private var originCode = "SIN"
    @State private var destCode = "HND"
    @State private var flightDate = Date()
    @State private var depTime = "10:00"
    @State private var arrTime = "15:30"
    @State private var status: FlightStatus = .scheduled
    @State private var terminal = "T3"
    @State private var gate = ""
    @State private var baggage = ""
    @State private var seat = ""
    @State private var cabin = "经济舱"
    @State private var aircraft = "A350-900"
    @State private var registration = ""
    @State private var pnr = ""
    @State private var notes = ""

    @State private var isLookingUp = false
    @State private var lookupMessage: String?
    @State private var lookupError = false
    @State private var savedTrigger = 0

    private var previewDistanceKm: Int {
        guard let o = AirportDirectory.byCode[originCode], let d = AirportDirectory.byCode[destCode], originCode != destCode else { return 0 }
        return AirportDirectory.distanceKm(from: o, to: d)
    }

    private var estimatedDurationMin: Int {
        guard previewDistanceKm > 0 else { return 120 }
        return Int((Double(previewDistanceKm) / 840.0) * 60.0 + 35.0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("实时航班号查询（自动填充）") {
                    HStack {
                        TextField("输入航班号（如 SQ634）", text: $flightNumber)
                            .textInputAutocapitalization(.characters)
                            .onChange(of: flightNumber) { _, newVal in
                                let prefix = String(newVal.trimmingCharacters(in: .whitespaces).uppercased().prefix(2))
                                if let detected = AirportDirectory.airlineByPrefix[prefix], airline.isEmpty {
                                    airline = detected
                                }
                            }

                        Button {
                            lookupLiveFlight()
                        } label: {
                            if isLookingUp {
                                ProgressView()
                            } else {
                                Text("实时查询")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.skyAccent, in: Capsule())
                            }
                        }
                        .disabled(isLookingUp || flightNumber.trimmingCharacters(in: .whitespaces).count < 3)
                    }

                    if let msg = lookupMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(lookupError ? .red : Color.skyAccent)
                    }

                    TextField("航空公司", text: $airline)
                    DatePicker("出发日期", selection: $flightDate, displayedComponents: .date)
                    Picker("航班状态", selection: $status) {
                        ForEach(FlightStatus.allCases) { st in
                            Text(st.title).tag(st)
                        }
                    }
                }

                Section("航线与时间") {
                    Picker("出发机场", selection: $originCode) {
                        ForEach(AirportDirectory.all) { ap in
                            Text("\(ap.code) · \(ap.city)").tag(ap.code)
                        }
                    }
                    Picker("到达机场", selection: $destCode) {
                        ForEach(AirportDirectory.all) { ap in
                            Text("\(ap.code) · \(ap.city)").tag(ap.code)
                        }
                    }
                    if previewDistanceKm > 0 {
                        Text("大圆航距约 \(previewDistanceKm.formatted()) km · 预计 \(estimatedDurationMin / 60)h \(estimatedDurationMin % 60)m")
                            .font(.caption)
                            .foregroundStyle(Color.skyAccent)
                    }
                    TextField("起飞时间（如 14:05）", text: $depTime)
                    TextField("到达时间（如 21:50）", text: $arrTime)
                }

                Section("登机与舱位") {
                    TextField("航站楼（如 T3）", text: $terminal)
                    TextField("登机口（如 A14）", text: $gate)
                    TextField("行李转盘", text: $baggage)
                    TextField("座位号（如 12A）", text: $seat)
                    Picker("舱位", selection: $cabin) {
                        ForEach(["经济舱", "超级经济舱", "公务舱", "头等舱"], id: \.self) { Text($0).tag($0) }
                    }
                    TextField("机型（如 A350-900）", text: $aircraft)
                    TextField("订座代码 PNR", text: $pnr)
                }

                Section("备注") {
                    TextField("记录休息室、餐食或靠窗视野...", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("添加新航班")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveFlight()
                    }
                    .disabled(flightNumber.trimmingCharacters(in: .whitespaces).isEmpty || originCode == destCode)
                }
            }
            .sensoryFeedback(.success, trigger: savedTrigger)
        }
    }

    private func lookupLiveFlight() {
        isLookingUp = true
        lookupMessage = nil
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let dayStr = fmt.string(from: flightDate)

        Task {
            do {
                let snap = try await FlightAPIService.shared.fetchLiveFlight(flightNumber: flightNumber, dateString: dayStr)
                await MainActor.run {
                    flightNumber = snap.flightNumber
                    if let a = snap.airline { airline = a }
                    if let o = snap.originCode, AirportDirectory.byCode[o] != nil { originCode = o }
                    if let d = snap.destCode, AirportDirectory.byCode[d] != nil { destCode = d }
                    if let dt = snap.depTime { depTime = dt }
                    if let at = snap.arrTime { arrTime = at }
                    if let t = snap.terminal { terminal = t }
                    if let g = snap.gate { gate = g }
                    if let b = snap.baggage { baggage = b }
                    if let ac = snap.aircraft { aircraft = ac }
                    if let reg = snap.registration { registration = reg }
                    status = snap.status
                    lookupError = false
                    lookupMessage = "已获取实时数据：\(snap.originCode ?? "--") → \(snap.destCode ?? "--")（\(snap.status.title)）"
                    isLookingUp = false
                }
            } catch {
                await MainActor.run {
                    lookupError = true
                    lookupMessage = error.localizedDescription
                    isLookingUp = false
                }
            }
        }
    }

    private func saveFlight() {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        let record = FlightRecord(
            flightNumber: flightNumber.trimmingCharacters(in: .whitespaces).uppercased(),
            airline: airline.trimmingCharacters(in: .whitespaces).isEmpty ? "航空公司" : airline,
            originCode: originCode,
            destCode: destCode,
            dateString: fmt.string(from: flightDate),
            depTime: depTime,
            arrTime: arrTime,
            durationMinutes: estimatedDurationMin,
            status: status,
            progress: status == .inflight ? 0.5 : (status == .landed ? 1.0 : 0.0),
            terminal: terminal.uppercased(),
            gate: gate.uppercased(),
            baggage: baggage,
            seat: seat.uppercased(),
            cabin: cabin,
            aircraft: aircraft,
            registration: registration,
            pnr: pnr.uppercased(),
            notes: notes,
            isSample: false
        )
        modelContext.insert(record)
        savedTrigger += 1
        dismiss()
    }
}
