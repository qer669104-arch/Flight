import Foundation
import ActivityKit

struct FlightActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var statusTitle: String
        var progress: Double
        var remainingText: String
        var gate: String
        var terminal: String
        var delayMinutes: Int
    }

    var flightNumber: String
    var airline: String
    var originCode: String
    var destCode: String
    var depTime: String
    var arrTime: String
}
