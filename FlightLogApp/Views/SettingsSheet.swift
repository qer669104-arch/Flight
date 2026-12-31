import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("flight_api_provider") private var providerRaw = FlightAPIProvider.airlabs.rawValue
    @AppStorage("airlabs_api_key") private var airlabsKey = ""
    @AppStorage("aerodatabox_api_key") private var aerodataboxKey = ""

    @State private var testFlight = "SQ634"
    @State private var isTesting = false
    @State private var testMessage: String?
    @State private var testSuccess = false

    private var selectedProvider: FlightAPIProvider {
        FlightAPIProvider(rawValue: providerRaw) ?? .airlabs
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("实时数据源", selection: $providerRaw) {
                        ForEach(FlightAPIProvider.allCases) { p in
                            Text(p.displayName).tag(p.rawValue)
                        }
                    }

                    if selectedProvider == .airlabs {
                        SecureField("粘贴 AirLabs API Key", text: $airlabsKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    } else {
                        SecureField("粘贴 RapidAPI (AeroDataBox) Key", text: $aerodataboxKey)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                } header: {
                    Text("实时航班 API 配置")
                } footer: {
                    Text(selectedProvider == .airlabs
                         ? "AirLabs 免费账号无需信用卡，支持实时登机口、延误及飞机 GPS 位置。注册地址：airlabs.co/signup"
                         : "AeroDataBox 在 RapidAPI 提供每月 600 次免费查询，支持历史与未来航班。")
                }

                Section("连接测试") {
                    HStack {
                        TextField("测试航班号（如 SQ634）", text: $testFlight)
                            .textInputAutocapitalization(.characters)
                        Button {
                            runTest()
                        } label: {
                            if isTesting {
                                ProgressView()
                            } else {
                                Text("测试")
                                    .fontWeight(.semibold)
                            }
                        }
                        .disabled(isTesting)
                    }

                    if let msg = testMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(testSuccess ? .green : .red)
                    }
                }
            }
            .navigationTitle("API 与数据源设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func runTest() {
        isTesting = true
        testMessage = nil
        Task {
            do {
                let snap = try await FlightAPIService.shared.fetchLiveFlight(flightNumber: testFlight)
                await MainActor.run {
                    testSuccess = true
                    testMessage = "连接成功：\(snap.flightNumber) (\(snap.originCode ?? "--") → \(snap.destCode ?? "--")) · 状态：\(snap.status.title)"
                    isTesting = false
                }
            } catch {
                await MainActor.run {
                    testSuccess = false
                    testMessage = error.localizedDescription
                    isTesting = false
                }
            }
        }
    }
}
