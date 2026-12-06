import Foundation
import ViewOptionsContract

/// Slow, obviously correct references written from the clauses of view-options alone.
nonisolated enum ZoomOp: Sendable {
    case zoomIn, zoomOut, actualSize
    case set(Double)
}

nonisolated enum ViewOptionsOracle {
    static let levels: [Double] = [0.7, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
    static let tolerance = 0.001
    static let minimum = 0.7
    static let maximum = 3.0
    static let snap = 0.04

    /// 1.2
    static func read(stored: Double?) -> Double {
        guard let stored, stored > 0 else { return 1.0 }
        return stored
    }

    /// 2.1
    static func zoomIn(_ z: Double) -> Double {
        levels.first { $0 - z > tolerance } ?? maximum
    }

    /// 2.2
    static func zoomOut(_ z: Double) -> Double {
        levels.last { z - $0 > tolerance } ?? minimum
    }

    /// 2.4
    static func canZoomIn(_ z: Double) -> Bool { maximum - z > tolerance }
    static func canZoomOut(_ z: Double) -> Bool { z - minimum > tolerance }

    /// 1.4
    static func percentage(_ z: Double) -> String {
        "\(Int((z * 100).rounded(.toNearestOrAwayFromZero)))%"
    }

    /// 1.5 (NaN leaves the zoom unchanged, handled by `apply`)
    static func clamp(_ z: Double) -> Double { min(max(z, minimum), maximum) }

    static func apply(_ op: ZoomOp, to z: Double) -> Double {
        switch op {
        case .zoomIn: zoomIn(z)
        case .zoomOut: zoomOut(z)
        case .actualSize: 1.0
        case .set(let value): value.isNaN ? z : clamp(value)
        }
    }

    /// 3.4: what a pinch ending at `product` (start × factor) stores.
    static func settle(_ product: Double) -> Double {
        if abs(product - 1.0) < snap { return 1.0 }
        return (product * 100).rounded(.toNearestOrAwayFromZero) / 100
    }
}

/// 3.2 and 3.4 as a state machine.
nonisolated struct PinchOracle {
    var start = 1.0
    var factor = 1.0
    var inProgress = false

    /// Returns the factor now, and the zoom stored when the event ends the pinch.
    mutating func event(_ phase: PinchPhase, _ magnification: Double, storedZoom: Double)
        -> (factor: Double, settled: Double?)
    {
        if phase == .began || !inProgress {
            start = storedZoom
            factor = 1
            inProgress = true
        }
        factor = min(max(factor * (1 + magnification), ViewOptionsOracle.minimum / start),
                     ViewOptionsOracle.maximum / start)
        switch phase {
        case .began, .changed:
            return (factor, nil)
        case .ended, .cancelled:
            inProgress = false
            return (factor, ViewOptionsOracle.clamp(ViewOptionsOracle.settle(start * factor)))
        }
    }
}
