import Foundation
import ActivityKit

@MainActor
final class FlightLiveActivityManager {
    static let shared = FlightLiveActivityManager()
    private init() {}

    func startOrUpdate(for flight: FlightRecord) -> Bool {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }

        let state = FlightActivityAttributes.ContentState(
            statusTitle: flight.status.title,
            progress: flight.status == .inflight ? max(0.05, flight.progress) : (flight.status == .landed ? 1.0 : 0.12),
            remainingText: flight.status == .inflight ? "剩余 \(flight.formattedRemaining)" : "预计 \(flight.formattedDuration)",
            gate: flight.gate.isEmpty ? "--" : flight.gate,
            terminal: flight.terminal.isEmpty ? "--" : flight.terminal,
            delayMinutes: flight.delayMinutes
        )

        if let existing = Activity<FlightActivityAttributes>.activities.first(where: { $0.attributes.flightNumber == flight.flightNumber }) {
            Task {
                await existing.update(ActivityContent(state: state, staleDate: nil))
            }
            return true
        }

        let attributes = FlightActivityAttributes(
            flightNumber: flight.flightNumber,
            airline: flight.airline,
            originCode: flight.originCode,
            destCode: flight.destCode,
            depTime: flight.depTime,
            arrTime: flight.arrTime
        )

        do {
            _ = try Activity<FlightActivityAttributes>.request(
                attributes: attributes,
                content: ActivityContent(state: state, staleDate: nil),
                pushType: nil
            )
            return true
        } catch {
            return false
        }
    }
}
