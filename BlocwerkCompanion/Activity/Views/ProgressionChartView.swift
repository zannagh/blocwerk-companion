import Charts
import SwiftUI

/// One of the progression charts: a smooth line over the buckets, an optional dashed trend, a y axis of the given
/// ticks, and a guide with a tooltip once a finger is held on it; any other drag scrolls the page. With too few values it says why it is empty.
struct ProgressionChartView: View {
    let title: String
    var caption: String?
    let points: [ChartPoint]
    let scale: ChartScale
    let stroke: Color
    var showsTrend = false
    let emptyText: String
    /// Called with +1 or -1 when the y axis is dragged down or up (the boulder chart's zoom).
    var onScaleStep: ((Int) -> Void)?
    /// Fewer values than this show `emptyText`.
    var minimumValues = 2

    @State private var inspected: ChartPoint?
    /// Where the finger is, and whether it was held long enough to read the chart.
    @State private var finger = CGPoint.zero
    @State private var isHeld = false

    /// Shorter than the magnifier's: a chart has no tap or pull to tell apart.
    private static let holdTime: Duration = .milliseconds(200)

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                Text(title).bwFont(.small).fontWeight(.semibold).foregroundStyle(.bwTextSecondary)
                if let caption {
                    Text(caption).bwFont(.caption).foregroundStyle(.bwTextSecondary.opacity(0.75)).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            if points.compactMap(\.value).count < minimumValues {
                Text(emptyText)
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity, minHeight: 72)
                    .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
                    .bwShadow(.sm)
            } else {
                chart
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var chart: some View {
        Chart {
            ForEach(TrendLine.runs(of: points), id: \.point.index) { entry in
                LineMark(x: .value("Bucket", entry.point.index), y: .value("Value", entry.point.value ?? 0), series: .value("Run", "run-\(entry.run)"))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(stroke)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            ForEach(lonePoints) { point in
                PointMark(x: .value("Bucket", point.index), y: .value("Value", point.value ?? 0))
                    .foregroundStyle(stroke)
                    .symbolSize(30)
            }
            if showsTrend, let trend = TrendLine.points(for: points) {
                ForEach(trend) { point in
                    LineMark(x: .value("Bucket", point.index), y: .value("Trend", point.value ?? 0), series: .value("Run", "trend"))
                        .interpolationMethod(.monotone)
                        .foregroundStyle(stroke.opacity(0.65))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                }
            }
            if let inspected, let value = inspected.value {
                RuleMark(x: .value("Bucket", inspected.index))
                    .foregroundStyle(.bwTextSecondary.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, spacing: 2, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) { tooltip(inspected) }
                PointMark(x: .value("Bucket", inspected.index), y: .value("Value", value))
                    .foregroundStyle(stroke)
                    .symbolSize(60)
            }
        }
        .chartXScale(domain: 0...max(1, points.count - 1))
        .chartYScale(domain: scale.min...scale.max)
        .chartYAxis { yAxis }
        .chartXAxis { xAxis }
        .chartOverlay { proxy in inspector(proxy) }
        .frame(height: 100)
        .padding(.vertical, BWSpace.l)
        .padding(.horizontal, BWSpace.l)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
        .overlay(alignment: .leading) { scaleHandle }
        .bwShadow(.sm)
    }

    /// A bucket between two empty ones has no line to join: it is drawn as a dot.
    private var lonePoints: [ChartPoint] {
        let runs = TrendLine.runs(of: points)
        return runs.filter { entry in runs.filter { $0.run == entry.run }.count == 1 }.map(\.point)
    }

    private var yAxis: some AxisContent {
        AxisMarks(position: .leading, values: scale.ticks.map(\.value)) { value in
            AxisGridLine().foregroundStyle(Color.bwBorder.opacity(0.45))
            AxisValueLabel(anchor: .trailing) {
                if let raw = value.as(Double.self), let tick = scale.ticks.first(where: { $0.value == raw }) {
                    Text(tick.label).font(.system(size: 9.6)).foregroundStyle(.bwTextSecondary)
                }
            }
        }
    }

    private var xAxis: some AxisContent {
        AxisMarks(values: TrendLine.axisIndices(count: points.count)) { value in
            AxisValueLabel {
                if let index = value.as(Int.self), points.indices.contains(index) {
                    Text(points[index].label).font(.system(size: 9.6)).foregroundStyle(.bwTextSecondary)
                }
            }
        }
    }

    private func tooltip(_ point: ChartPoint) -> some View {
        Text(point.tip)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.bwBgSurface)
            .padding(.horizontal, BWSpace.m)
            .padding(.vertical, 3)
            .background(.bwTextHeading, in: .rect(cornerRadius: BWRadius.sm))
            .fixedSize()
    }

    private func inspector(_ proxy: ChartProxy) -> some View {
        GeometryReader { geometry in
            Rectangle().fill(.clear).contentShape(.rect)
                .gesture(
                    PanelPressGesture(
                        holdTime: Self.holdTime,
                        down: {},
                        moved: { point in
                            finger = point
                            if isHeld {
                                inspect(proxy, geometry)
                            }
                        },
                        held: {
                            isHeld = true
                            inspect(proxy, geometry)
                        },
                        up: {
                            isHeld = false
                            inspected = nil
                        }))
        }
    }

    /// The bucket nearest to the finger.
    private func inspect(_ proxy: ChartProxy, _ geometry: GeometryProxy) {
        guard let frame = proxy.plotFrame, let x: Double = proxy.value(atX: finger.x - geometry[frame].origin.x) else {
            return
        }
        inspected = points.min { abs(Double($0.index) - x) < abs(Double($1.index) - x) }
    }

    /// The left strip that zooms the boulder axis: drag down for more grades, up for fewer.
    @ViewBuilder
    private var scaleHandle: some View {
        if let onScaleStep {
            AxisDragStrip(onStep: onScaleStep)
        }
    }
}
