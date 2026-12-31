import ActivityKit
import WidgetKit
import SwiftUI

@main
struct FlightLogWidgetBundle: WidgetBundle {
    var body: some Widget {
        FlightLogLiveActivity()
    }
}

struct FlightLogLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FlightActivityAttributes.self) { context in
            VStack(spacing: 10) {
                HStack {
                    Text(context.attributes.flightNumber)
                        .font(.system(.caption, design: .monospaced, weight: .bold))
                        .foregroundStyle(.white)
                    Text(context.attributes.airline)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(context.state.statusTitle)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                }

                HStack {
                    VStack(alignment: .leading) {
                        Text(context.attributes.originCode)
                            .font(.system(size: 24, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                        Text(context.attributes.depTime)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 4) {
                        Text(context.state.remainingText)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                        ProgressView(value: context.state.progress)
                            .tint(Color(red: 0.22, green: 0.74, blue: 0.97))
                    }
                    .padding(.horizontal, 10)

                    VStack(alignment: .trailing) {
                        Text(context.attributes.destCode)
                            .font(.system(size: 24, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                        Text(context.attributes.arrTime)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    Label("航站楼 \(context.state.terminal)", systemImage: "building.2")
                    Spacer()
                    Label("登机口 \(context.state.gate)", systemImage: "door.left.hand.open")
                        .foregroundStyle(Color(red: 0.98, green: 0.75, blue: 0.14))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            }
            .padding(16)
            .activityBackgroundTint(Color(red: 0.05, green: 0.07, blue: 0.12))
            .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading) {
                        Text(context.attributes.originCode)
                            .font(.system(.title2, design: .monospaced, weight: .black))
                        Text(context.attributes.depTime)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing) {
                        Text(context.attributes.destCode)
                            .font(.system(.title2, design: .monospaced, weight: .black))
                        Text("登机口 \(context.state.gate)")
                            .font(.caption2.bold())
                            .foregroundStyle(Color(red: 0.98, green: 0.75, blue: 0.14))
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        ProgressView(value: context.state.progress)
                            .tint(Color(red: 0.22, green: 0.74, blue: 0.97))
                        HStack {
                            Text(context.attributes.flightNumber)
                                .font(.caption2.monospaced().bold())
                            Spacer()
                            Text(context.state.remainingText)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                        }
                    }
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Image(systemName: "airplane")
                        .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
                    Text(context.attributes.originCode)
                        .font(.caption2.monospaced().bold())
                }
            } compactTrailing: {
                Text(context.attributes.destCode)
                    .font(.caption2.monospaced().bold())
                    .foregroundStyle(Color(red: 0.20, green: 0.83, blue: 0.60))
            } minimal: {
                Image(systemName: "airplane")
                    .foregroundStyle(Color(red: 0.22, green: 0.74, blue: 0.97))
            }
        }
    }
}
