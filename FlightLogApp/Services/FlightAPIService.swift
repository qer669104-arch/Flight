import Foundation
import SwiftUI

enum FlightAPIProvider: String, CaseIterable, Identifiable {
    case airlabs = "airlabs"
    case aerodatabox = "aerodatabox"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .airlabs: return "AirLabs（免信用卡免费）"
        case .aerodatabox: return "AeroDataBox（RapidAPI）"
        }
    }
}

struct LiveFlightSnapshot {
    var flightNumber: String
    var airline: String?
    var originCode: String?
    var destCode: String?
    var depTime: String?
    var arrTime: String?
    var durationMinutes: Int?
    var terminal: String?
    var gate: String?
    var baggage: String?
    var aircraft: String?
    var registration: String?
    var status: FlightStatus
    var delayMinutes: Int
    var liveLat: Double?
    var liveLng: Double?
    var liveHeading: Double?
    var liveAltitudeMeters: Double?
    var liveSpeedKmh: Double?
}

enum FlightAPIError: LocalizedError {
    case missingAPIKey
    case invalidFlightNumber
    case httpError(Int)
    case notFound
    case decodeFailed

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "请先在右上角「设置」中填入实时航班 API Key。"
        case .invalidFlightNumber:
            return "请输入有效的航班号（例如 SQ634 或 CA981）。"
        case .httpError(let code):
            return "API 请求失败（HTTP \(code)），请检查 API Key 或额度。"
        case .notFound:
            return "暂未查到该航班的实时动态（可能不在当前运营窗口内）。"
        case .decodeFailed:
            return "接口返回数据解析失败。"
        }
    }
}

actor FlightAPIService {
    static let shared = FlightAPIService()

    func fetchLiveFlight(flightNumber: String, dateString: String? = nil) async throws -> LiveFlightSnapshot {
        let cleaned = flightNumber.replacingOccurrences(of: " ", with: "").uppercased()
        guard cleaned.count >= 3 else { throw FlightAPIError.invalidFlightNumber }

        let defaults = UserDefaults.standard
        let providerRaw = defaults.string(forKey: "flight_api_provider") ?? FlightAPIProvider.airlabs.rawValue
        let provider = FlightAPIProvider(rawValue: providerRaw) ?? .airlabs

        switch provider {
        case .airlabs:
            let key = defaults.string(forKey: "airlabs_api_key")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !key.isEmpty else { throw FlightAPIError.missingAPIKey }
            return try await fetchFromAirLabs(flightIATA: cleaned, apiKey: key)

        case .aerodatabox:
            let key = defaults.string(forKey: "aerodatabox_api_key")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !key.isEmpty else { throw FlightAPIError.missingAPIKey }
            return try await fetchFromAeroDataBox(flightNumber: cleaned, dateString: dateString, apiKey: key)
        }
    }

    // MARK: - AirLabs API v9 (https://airlabs.co/api/v9/flight)
    private func fetchFromAirLabs(flightIATA: String, apiKey: String) async throws -> LiveFlightSnapshot {
        var comps = URLComponents(string: "https://airlabs.co/api/v9/flight")!
        comps.queryItems = [
            URLQueryItem(name: "flight_iata", value: flightIATA),
            URLQueryItem(name: "api_key", value: apiKey)
        ]
        guard let url = comps.url else { throw FlightAPIError.invalidFlightNumber }

        let (data, response) = try await URLSession.shared.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw FlightAPIError.httpError(http.statusCode)
        }

        let decoded = try JSONDecoder().decode(AirLabsEnvelope.self, from: data)
        guard let f = decoded.response else { throw FlightAPIError.notFound }

        let status = mapStatus(f.status, delayed: f.delayed ?? 0)
        let prefix = String(flightIATA.prefix(2))
        let fallbackAirline = AirportDirectory.airlineByPrefix[prefix]

        return LiveFlightSnapshot(
            flightNumber: f.flight_iata ?? flightIATA,
            airline: f.airline_name ?? fallbackAirline,
            originCode: f.dep_iata,
            destCode: f.arr_iata,
            depTime: extractHHmm(f.dep_estimated ?? f.dep_time),
            arrTime: extractHHmm(f.arr_estimated ?? f.arr_time),
            durationMinutes: f.duration,
            terminal: f.dep_terminal,
            gate: f.dep_gate,
            baggage: f.arr_baggage,
            aircraft: f.aircraft_icao,
            registration: f.reg_number,
            status: status,
            delayMinutes: max(0, f.delayed ?? 0),
            liveLat: f.lat,
            liveLng: f.lng,
            liveHeading: f.dir,
            liveAltitudeMeters: f.alt,
            liveSpeedKmh: f.speed
        )
    }

    // MARK: - AeroDataBox RapidAPI (https://aerodatabox.p.rapidapi.com/flights/number/{flight}/{date})
    private func fetchFromAeroDataBox(flightNumber: String, dateString: String?, apiKey: String) async throws -> LiveFlightSnapshot {
        let day = (dateString?.isEmpty == false) ? dateString! : Self.todayString()
        guard let url = URL(string: "https://aerodatabox.p.rapidapi.com/flights/number/\(flightNumber)/\(day)") else {
            throw FlightAPIError.invalidFlightNumber
        }

        var req = URLRequest(url: url)
        req.setValue(apiKey, forHTTPHeaderField: "X-RapidAPI-Key")
        req.setValue("aerodatabox.p.rapidapi.com", forHTTPHeaderField: "X-RapidAPI-Host")

        let (data, response) = try await URLSession.shared.data(for: req)
        if let http = response as? HTTPURLResponse {
            if http.statusCode == 204 || http.statusCode == 404 { throw FlightAPIError.notFound }
            if !(200...299).contains(http.statusCode) { throw FlightAPIError.httpError(http.statusCode) }
        }

        let items = try JSONDecoder().decode([AeroDataBoxFlight].self, from: data)
        guard let f = items.first else { throw FlightAPIError.notFound }

        let status = mapStatus(f.status, delayed: 0)
        return LiveFlightSnapshot(
            flightNumber: f.number ?? flightNumber,
            airline: f.airline?.name,
            originCode: f.departure?.airport?.iata,
            destCode: f.arrival?.airport?.iata,
            depTime: extractHHmm(f.departure?.revisedTime?.local ?? f.departure?.scheduledTime?.local),
            arrTime: extractHHmm(f.arrival?.revisedTime?.local ?? f.arrival?.scheduledTime?.local),
            durationMinutes: nil,
            terminal: f.departure?.terminal,
            gate: f.departure?.gate,
            baggage: f.arrival?.baggageBelt,
            aircraft: f.aircraft?.model,
            registration: f.aircraft?.reg,
            status: status,
            delayMinutes: status == .delayed ? 20 : 0,
            liveLat: f.location?.lat,
            liveLng: f.location?.lon,
            liveHeading: f.location?.track,
            liveAltitudeMeters: nil,
            liveSpeedKmh: nil
        )
    }

    private func mapStatus(_ raw: String?, delayed: Int) -> FlightStatus {
        let s = (raw ?? "").lowercased()
        if s.contains("en-route") || s.contains("enroute") || s.contains("active") || s.contains("departed") {
            return .inflight
        }
        if s.contains("boarding") { return .boarding }
        if s.contains("landed") || s.contains("arrived") { return .landed }
        if s.contains("delay") || delayed > 15 { return .delayed }
        return .scheduled
    }

    private func extractHHmm(_ raw: String?) -> String? {
        guard let raw, raw.count >= 5 else { return nil }
        if let range = raw.range(of: #"\d{2}:\d{2}"#, options: .regularExpression) {
            return String(raw[range])
        }
        return nil
    }

    private static func todayString() -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return fmt.string(from: Date())
    }
}

// MARK: - DTOs
private struct AirLabsEnvelope: Decodable {
    let response: AirLabsFlight?
}

private struct AirLabsFlight: Decodable {
    let flight_iata: String?
    let airline_name: String?
    let dep_iata: String?
    let arr_iata: String?
    let dep_terminal: String?
    let dep_gate: String?
    let arr_baggage: String?
    let dep_time: String?
    let dep_estimated: String?
    let arr_time: String?
    let arr_estimated: String?
    let duration: Int?
    let status: String?
    let delayed: Int?
    let aircraft_icao: String?
    let reg_number: String?
    let lat: Double?
    let lng: Double?
    let dir: Double?
    let alt: Double?
    let speed: Double?
}

private struct AeroDataBoxFlight: Decodable {
    struct Airline: Decodable { let name: String? }
    struct AirportRef: Decodable { let iata: String? }
    struct TimeObj: Decodable { let local: String? }
    struct Movement: Decodable {
        let airport: AirportRef?
        let scheduledTime: TimeObj?
        let revisedTime: TimeObj?
        let terminal: String?
        let gate: String?
        let baggageBelt: String?
    }
    struct Aircraft: Decodable { let model: String?; let reg: String? }
    struct Location: Decodable { let lat: Double?; let lon: Double?; let track: Double? }

    let number: String?
    let status: String?
    let airline: Airline?
    let departure: Movement?
    let arrival: Movement?
    let aircraft: Aircraft?
    let location: Location?
}

extension FlightRecord {
    /// 将实时 API 快照应用到当前航班并自动计算飞行进度
    func applyLiveSnapshot(_ snap: LiveFlightSnapshot) {
        if let a = snap.airline, !a.isEmpty { airline = a }
        if let o = snap.originCode, !o.isEmpty { originCode = o }
        if let d = snap.destCode, !d.isEmpty { destCode = d }
        if let dt = snap.depTime { depTime = dt }
        if let at = snap.arrTime { arrTime = at }
        if let dur = snap.durationMinutes, dur > 0 { durationMinutes = dur }
        if let t = snap.terminal, !t.isEmpty { terminal = t }
        if let g = snap.gate, !g.isEmpty { gate = g }
        if let b = snap.baggage, !b.isEmpty { baggage = b }
        if let ac = snap.aircraft, !ac.isEmpty { aircraft = ac }
        if let reg = snap.registration, !reg.isEmpty { registration = reg }

        status = snap.status
        delayMinutes = snap.delayMinutes
        liveLat = snap.liveLat
        liveLng = snap.liveLng
        liveHeading = snap.liveHeading
        liveAltitudeMeters = snap.liveAltitudeMeters
        liveSpeedKmh = snap.liveSpeedKmh
        lastSyncedAt = Date()

        // 若有实时 GPS 坐标，根据已飞里程动态推算飞行进度
        if let lat = snap.liveLat, let lng = snap.liveLng, let o = originAirport, let d = destAirport {
            let total = Double(max(1, AirportDirectory.distanceKm(from: o, to: d)))
            let flown = Double(AirportDirectory.distanceKm(lat1: o.latitude, lon1: o.longitude, lat2: lat, lon2: lng))
            progress = min(0.98, max(0.04, flown / total))
        } else if snap.status == .landed {
            progress = 1.0
        }
    }
}
