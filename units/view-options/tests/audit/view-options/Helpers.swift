import Foundation
import Observation
import ViewOptionsContract
import ViewOptions

let storedZoomKey = "ViewZoom"
let storedAppearanceKey = "AppAppearance"

/// A zoom over `suite`, with `stored` written to "ViewZoom" first when given.
func makeZoom(_ suite: DefaultsSuite, stored: Double? = nil) -> any ViewZoomControlling {
    if let stored { suite.defaults.set(stored, forKey: storedZoomKey) }
    return ViewOptionsUnit.makeZoom(defaults: suite.defaults)
}

func perform(_ op: ZoomOp, on zoom: any ViewZoomControlling) {
    switch op {
    case .zoomIn: zoom.zoomIn()
    case .zoomOut: zoom.zoomOut()
    case .actualSize: zoom.actualSize()
    case .set(let value): zoom.setZoom(value)
    }
}

func storedZoom(_ suite: DefaultsSuite) -> Double? {
    suite.defaults.object(forKey: storedZoomKey) as? Double
}

func randomZoom(_ rng: inout SplitMix64) -> Double {
    Double.random(in: 0.7 ... 3.0, using: &rng)
}

func randomOp(_ rng: inout SplitMix64) -> ZoomOp {
    switch Int.random(in: 0 ..< 6, using: &rng) {
    case 0, 1: return .zoomIn
    case 2, 3: return .zoomOut
    case 4: return .actualSize
    default:
        let specials: [Double] = [.nan, .infinity, -.infinity, 0, -1, 5, 0.5]
        if Bool.random(using: &rng) { return .set(specials.randomElement(using: &rng)!) }
        return .set(Double.random(in: -1 ... 5, using: &rng))
    }
}

/// A zoom that records `setZoom` calls (for 3.4).
@Observable
final class SpyZoom: ViewZoomControlling {
    var zoom: Double
    var setCalls: [Double] = []
    init(zoom: Double) { self.zoom = zoom }
    var canZoomIn: Bool { true }
    var canZoomOut: Bool { true }
    func zoomIn() {}
    func zoomOut() {}
    func actualSize() { zoom = 1.0 }
    func setZoom(_ zoom: Double) { setCalls.append(zoom); self.zoom = zoom }
    func percentageText() -> String { "" }
}

/// An `apply` that records what it is given (for 4.x).
final class ApplyRecorder {
    var calls: [AppAppearance] = []
}
