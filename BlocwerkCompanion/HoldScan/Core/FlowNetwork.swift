/// Finds the cheapest set of connections to cut between two groups of nodes (minimum cut by maximum flow).
struct FlowNetwork {
    private var target: [Int32] = []
    /// What a connection still takes. Each has its way back right after it.
    private var left: [Float] = []
    private var outgoing: [[Int32]]
    /// Less than this is nothing: rounding must not keep the search going.
    private static let nothing: Float = 1e-5

    init(nodes: Int) {
        outgoing = Array(repeating: [], count: nodes)
    }

    /// Connects two nodes, the same both ways.
    mutating func join(_ first: Int, _ second: Int, capacity: Float) {
        outgoing[first].append(Int32(target.count))
        target.append(Int32(second))
        left.append(capacity)
        outgoing[second].append(Int32(target.count))
        target.append(Int32(first))
        left.append(capacity)
    }

    /// Which nodes stay with the sources when the cheapest cut is made.
    mutating func sourceSide(from sources: [Int], to sinks: [Int]) -> [Bool] {
        var isSink = [Bool](repeating: false, count: outgoing.count)
        sinks.forEach { isSink[$0] = true }
        while true {
            // Stopped: the answer is not used.
            if Task.isCancelled {
                return [Bool](repeating: true, count: outgoing.count)
            }
            // The shortest way that still takes something, by breadth.
            var arrival = [Int32](repeating: -1, count: outgoing.count)
            var seen = [Bool](repeating: false, count: outgoing.count)
            sources.forEach { seen[$0] = true }
            var queue = sources
            var next = 0
            var end: Int?
            while next < queue.count, end == nil {
                let node = queue[next]
                next += 1
                for connection in outgoing[node] where left[Int(connection)] > Self.nothing {
                    let other = Int(target[Int(connection)])
                    guard !seen[other] else {
                        continue
                    }
                    seen[other] = true
                    arrival[other] = connection
                    queue.append(other)
                    if isSink[other] {
                        end = other
                        break
                    }
                }
            }
            guard let end else {
                return seen
            }
            fill(wayTo: end, arrival)
        }
    }

    private mutating func fill(wayTo end: Int, _ arrival: [Int32]) {
        var way: [Int] = []
        var node = end
        while arrival[node] >= 0 {
            let connection = Int(arrival[node])
            way.append(connection)
            node = Int(target[connection ^ 1])
        }
        let amount = way.map { left[$0] }.min() ?? 0
        for connection in way {
            left[connection] -= amount
            left[connection ^ 1] += amount
        }
    }
}
