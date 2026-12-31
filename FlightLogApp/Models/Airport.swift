import Foundation
import CoreLocation

struct Airport: Identifiable, Hashable, Codable {
    var id: String { code }
    let code: String
    let name: String
    let city: String
    let country: String
    let latitude: Double
    let longitude: Double
    let timeZoneLabel: String

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum AirportDirectory {
    static let all: [Airport] = [
        Airport(code: "SIN", name: "新加坡樟宜", city: "新加坡", country: "新加坡", latitude: 1.3502, longitude: 103.9940, timeZoneLabel: "UTC+8"),
        Airport(code: "HKG", name: "香港国际", city: "香港", country: "中国香港", latitude: 22.3080, longitude: 113.9185, timeZoneLabel: "UTC+8"),
        Airport(code: "PVG", name: "上海浦东", city: "上海", country: "中国", latitude: 31.1434, longitude: 121.8050, timeZoneLabel: "UTC+8"),
        Airport(code: "PEK", name: "北京首都", city: "北京", country: "中国", latitude: 40.0801, longitude: 116.5850, timeZoneLabel: "UTC+8"),
        Airport(code: "CAN", name: "广州白云", city: "广州", country: "中国", latitude: 23.4000, longitude: 113.3000, timeZoneLabel: "UTC+8"),
        Airport(code: "TPE", name: "台北桃园", city: "台北", country: "中国台湾", latitude: 25.0777, longitude: 121.2330, timeZoneLabel: "UTC+8"),
        Airport(code: "HND", name: "东京羽田", city: "东京", country: "日本", latitude: 35.5497, longitude: 139.7870, timeZoneLabel: "UTC+9"),
        Airport(code: "NRT", name: "东京成田", city: "东京", country: "日本", latitude: 35.7640, longitude: 140.3920, timeZoneLabel: "UTC+9"),
        Airport(code: "KIX", name: "大阪关西", city: "大阪", country: "日本", latitude: 34.4305, longitude: 135.2300, timeZoneLabel: "UTC+9"),
        Airport(code: "ICN", name: "首尔仁川", city: "首尔", country: "韩国", latitude: 37.4690, longitude: 126.4500, timeZoneLabel: "UTC+9"),
        Airport(code: "BKK", name: "曼谷素万那普", city: "曼谷", country: "泰国", latitude: 13.6811, longitude: 100.7473, timeZoneLabel: "UTC+7"),
        Airport(code: "KUL", name: "吉隆坡国际", city: "吉隆坡", country: "马来西亚", latitude: 2.7000, longitude: 101.7000, timeZoneLabel: "UTC+8"),
        Airport(code: "CGK", name: "雅加达苏加诺-哈达", city: "雅加达", country: "印度尼西亚", latitude: -6.1256, longitude: 106.6559, timeZoneLabel: "UTC+7"),
        Airport(code: "SYD", name: "悉尼国际", city: "悉尼", country: "澳大利亚", latitude: -33.9461, longitude: 151.1770, timeZoneLabel: "UTC+11"),
        Airport(code: "MEL", name: "墨尔本国际", city: "墨尔本", country: "澳大利亚", latitude: -37.6733, longitude: 144.8430, timeZoneLabel: "UTC+11"),
        Airport(code: "DXB", name: "迪拜国际", city: "迪拜", country: "阿联酋", latitude: 25.2528, longitude: 55.3644, timeZoneLabel: "UTC+4"),
        Airport(code: "DOH", name: "多哈哈马德", city: "多哈", country: "卡塔尔", latitude: 25.2731, longitude: 51.6081, timeZoneLabel: "UTC+3"),
        Airport(code: "LHR", name: "伦敦希思罗", city: "伦敦", country: "英国", latitude: 51.4775, longitude: -0.4614, timeZoneLabel: "UTC+0"),
        Airport(code: "CDG", name: "巴黎戴高乐", city: "巴黎", country: "法国", latitude: 49.0097, longitude: 2.5478, timeZoneLabel: "UTC+1"),
        Airport(code: "FRA", name: "法兰克福", city: "法兰克福", country: "德国", latitude: 50.0333, longitude: 8.5706, timeZoneLabel: "UTC+1"),
        Airport(code: "AMS", name: "阿姆斯特丹史基浦", city: "阿姆斯特丹", country: "荷兰", latitude: 52.3086, longitude: 4.7639, timeZoneLabel: "UTC+1"),
        Airport(code: "JFK", name: "纽约肯尼迪", city: "纽约", country: "美国", latitude: 40.6399, longitude: -73.7787, timeZoneLabel: "UTC-5"),
        Airport(code: "LAX", name: "洛杉矶国际", city: "洛杉矶", country: "美国", latitude: 33.9425, longitude: -118.4080, timeZoneLabel: "UTC-8"),
        Airport(code: "SFO", name: "旧金山国际", city: "旧金山", country: "美国", latitude: 37.6190, longitude: -122.3749, timeZoneLabel: "UTC-8"),
        Airport(code: "YVR", name: "温哥华国际", city: "温哥华", country: "加拿大", latitude: 49.1939, longitude: -123.1840, timeZoneLabel: "UTC-8")
    ]

    static let byCode: [String: Airport] = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })

    static let airlineByPrefix: [String: String] = [
        "SQ": "新加坡航空", "TR": "酷航", "CX": "国泰航空", "MU": "中国东方航空",
        "CA": "中国国际航空", "CZ": "中国南方航空", "HU": "海南航空", "NH": "全日空",
        "JL": "日本航空", "KE": "大韩航空", "BR": "长荣航空", "CI": "中华航空",
        "JX": "星宇航空", "QF": "澳洲航空", "EK": "阿联酋航空", "QR": "卡塔尔航空",
        "BA": "英国航空", "LH": "汉莎航空", "AF": "法国航空", "UA": "美国联合航空"
    ]

    static func distanceKm(from a: Airport, to b: Airport) -> Int {
        distanceKm(lat1: a.latitude, lon1: a.longitude, lat2: b.latitude, lon2: b.longitude)
    }

    static func distanceKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Int {
        let r = 6371.0
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let rLat1 = lat1 * .pi / 180
        let rLat2 = lat2 * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(rLat1) * cos(rLat2) * sin(dLon / 2) * sin(dLon / 2)
        return Int((2 * r * asin(min(1.0, sqrt(h)))).rounded())
    }

    static func greatCircleCoordinates(from start: CLLocationCoordinate2D, to end: CLLocationCoordinate2D, steps: Int = 64) -> [CLLocationCoordinate2D] {
        let lat1 = start.latitude * .pi / 180
        let lon1 = start.longitude * .pi / 180
        let lat2 = end.latitude * .pi / 180
        let lon2 = end.longitude * .pi / 180

        let d = 2 * asin(sqrt(pow(sin((lat1 - lat2) / 2), 2) + cos(lat1) * cos(lat2) * pow(sin((lon1 - lon2) / 2), 2)))
        guard d > 0.0001 else { return [start, end] }

        return (0...steps).map { i in
            let f = Double(i) / Double(steps)
            let a = sin((1 - f) * d) / sin(d)
            let b = sin(f * d) / sin(d)
            let x = a * cos(lat1) * cos(lon1) + b * cos(lat2) * cos(lon2)
            let y = a * cos(lat1) * sin(lon1) + b * cos(lat2) * sin(lon2)
            let z = a * sin(lat1) + b * sin(lat2)
            let lat = atan2(z, sqrt(x * x + y * y)) * 180 / .pi
            let lon = atan2(y, x) * 180 / .pi
            return CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
    }

    static func midpoint(from a: Airport, to b: Airport) -> CLLocationCoordinate2D {
        let pts = greatCircleCoordinates(from: a.coordinate, to: b.coordinate, steps: 2)
        return pts.count > 1 ? pts[1] : a.coordinate
    }
}
