import Foundation
import SwiftUI
import SwiftData
import CoreLocation

enum FlightStatus: String, CaseIterable, Codable, Identifiable {
    case scheduled = "scheduled"
    case boarding  = "boarding"
    case inflight  = "inflight"
    case delayed   = "delayed"
    case landed    = "landed"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .scheduled: return "准点计划"
        case .boarding:  return "正在登机"
        case .inflight:  return "飞行中"
        case .delayed:   return "航班延误"
        case .landed:    return "已降落"
        }
    }

    var accentColor: Color {
        switch self {
        case .scheduled: return Color(red: 0.13, green: 0.77, blue: 0.37)
        case .boarding:  return Color(red: 0.96, green: 0.62, blue: 0.04)
        case .inflight:  return Color(red: 0.22, green: 0.74, blue: 0.97)
        case .delayed:   return Color(red: 0.96, green: 0.25, blue: 0.37)
        case .landed:    return Color.secondary
        }
    }

    var phaseIndex: Int {
        switch self {
        case .scheduled: return 1
        case .boarding:  return 2
        case .inflight:  return 4
        case .delayed:   return 1
        case .landed:    return 5
        }
    }
}

@Model
final class FlightRecord {
    @Attribute(.unique) var id: UUID
    var flightNumber: String
    var airline: String
    var originCode: String
    var destCode: String
    var dateString: String
    var depTime: String
    var arrTime: String
    var durationMinutes: Int
    var statusRaw: String
    var progress: Double
    var terminal: String
    var gate: String
    var baggage: String
    var seat: String
    var cabin: String
    var aircraft: String
    var registration: String
    var pnr: String
    var delayMinutes: Int
    var notes: String
    var isSample: Bool

    // 实时 ADS-B / API 位置遥测字段
    var liveLat: Double?
    var liveLng: Double?
    var liveHeading: Double?
    var liveAltitudeMeters: Double?
    var liveSpeedKmh: Double?
    var lastSyncedAt: Date?

    init(
        id: UUID = UUID(),
        flightNumber: String,
        airline: String,
        originCode: String,
        destCode: String,
        dateString: String,
        depTime: String,
        arrTime: String,
        durationMinutes: Int,
        status: FlightStatus = .scheduled,
        progress: Double = 0,
        terminal: String = "",
        gate: String = "",
        baggage: String = "",
        seat: String = "",
        cabin: String = "经济舱",
        aircraft: String = "",
        registration: String = "",
        pnr: String = "",
        delayMinutes: Int = 0,
        notes: String = "",
        isSample: Bool = false
    ) {
        self.id = id
        self.flightNumber = flightNumber
        self.airline = airline
        self.originCode = originCode
        self.destCode = destCode
        self.dateString = dateString
        self.depTime = depTime
        self.arrTime = arrTime
        self.durationMinutes = durationMinutes
        self.statusRaw = status.rawValue
        self.progress = progress
        self.terminal = terminal
        self.gate = gate
        self.baggage = baggage
        self.seat = seat
        self.cabin = cabin
        self.aircraft = aircraft
        self.registration = registration
        self.pnr = pnr
        self.delayMinutes = delayMinutes
        self.notes = notes
        self.isSample = isSample
    }

    var status: FlightStatus {
        get { FlightStatus(rawValue: statusRaw) ?? .scheduled }
        set { statusRaw = newValue.rawValue }
    }

    var isUpcoming: Bool { status != .landed }
    var originAirport: Airport? { AirportDirectory.byCode[originCode] }
    var destAirport: Airport? { AirportDirectory.byCode[destCode] }

    var liveCoordinate: CLLocationCoordinate2D? {
        guard let lat = liveLat, let lng = liveLng else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    var distanceKm: Int {
        guard let o = originAirport, let d = destAirport else { return 0 }
        return AirportDirectory.distanceKm(from: o, to: d)
    }

    var yearString: String { String(dateString.prefix(4)) }

    var formattedDuration: String {
        let h = durationMinutes / 60
        let m = durationMinutes % 60
        return h > 0 ? String(format: "%dh %02dm", h, m) : "\(m)m"
    }

    var remainingMinutes: Int {
        max(0, Int(Double(durationMinutes) * (1.0 - progress)))
    }

    var formattedRemaining: String {
        let h = remainingMinutes / 60
        let m = remainingMinutes % 60
        return h > 0 ? String(format: "%dh %02dm", h, m) : "\(m)m"
    }

    static func sampleFlights() -> [FlightRecord] {
        [
            FlightRecord(
                flightNumber: "SQ 634", airline: "新加坡航空", originCode: "SIN", destCode: "HND",
                dateString: "2027-01-03", depTime: "14:05", arrTime: "21:50", durationMinutes: 405,
                status: .inflight, progress: 0.62, terminal: "T3", gate: "A14", baggage: "11",
                seat: "12A", cabin: "公务舱", aircraft: "A350-900", registration: "9V-SMU", pnr: "SQ8K2M",
                notes: "靠窗座位视野极佳，机上 Wi-Fi 流畅。", isSample: true
            ),
            FlightRecord(
                flightNumber: "NH 843", airline: "全日空", originCode: "HND", destCode: "SIN",
                dateString: "2027-01-10", depTime: "00:35", arrTime: "07:15", durationMinutes: 460,
                status: .scheduled, progress: 0.0, terminal: "T3", gate: "108", baggage: "T2-34",
                seat: "21K", cabin: "经济舱", aircraft: "B787-9", registration: "JA894A", pnr: "NH9P4L",
                notes: "红眼返程航班，提前 2 小时到达羽田 T3。", isSample: true
            ),
            FlightRecord(
                flightNumber: "SQ 322", airline: "新加坡航空", originCode: "SIN", destCode: "LHR",
                dateString: "2026-10-18", depTime: "23:45", arrTime: "06:25", durationMinutes: 820,
                status: .landed, progress: 1.0, terminal: "T3", gate: "B4", baggage: "T2-07",
                seat: "42A", cabin: "超级经济舱", aircraft: "A380-800", registration: "9V-SKW", pnr: "SQ4L1R",
                notes: "A380 上层客舱非常安静，提前落地希思罗。", isSample: true
            ),
            FlightRecord(
                flightNumber: "CX 716", airline: "国泰航空", originCode: "SIN", destCode: "HKG",
                dateString: "2026-08-12", depTime: "18:00", arrTime: "22:05", durationMinutes: 245,
                status: .landed, progress: 1.0, terminal: "T4", gate: "G8", baggage: "09",
                seat: "16K", cabin: "公务舱", aircraft: "A350-1000", registration: "B-LXD", pnr: "CX7T3W", delayMinutes: 22,
                notes: "香港落地前略有雷雨盘旋。", isSample: true
            ),
            FlightRecord(
                flightNumber: "SQ 231", airline: "新加坡航空", originCode: "SIN", destCode: "SYD",
                dateString: "2025-12-20", depTime: "00:45", arrTime: "11:50", durationMinutes: 485,
                status: .landed, progress: 1.0, terminal: "T3", gate: "B8", baggage: "04",
                seat: "19A", cabin: "经济舱", aircraft: "A380-800", pnr: "SQ6Y8N",
                notes: "南半球跨年之旅。", isSample: true
            ),
            FlightRecord(
                flightNumber: "SQ 32", airline: "新加坡航空", originCode: "SIN", destCode: "SFO",
                dateString: "2025-07-14", depTime: "09:15", arrTime: "09:50", durationMinutes: 935,
                status: .landed, progress: 1.0, terminal: "T3", gate: "A10", baggage: "14",
                seat: "31K", cabin: "超级经济舱", aircraft: "A350-900ULR", pnr: "SQ9U1Z",
                notes: "超长跨太平洋直飞。", isSample: true
            )
        ]
    }
}
