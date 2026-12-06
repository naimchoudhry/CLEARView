// clear-implements: view-options#3.1
// clear-implements: view-options#3.2
// clear-implements: view-options#3.3
// clear-implements: view-options#3.4
// clear-implements: view-options#3.5
import AppKit
import ViewOptionsContract
import WebKit

/// Pinching on the trackpad zooms between the smallest and largest levels, in any window that shows pages (the
/// viewer windows, the guide, Version History). While pinching, the window's web views are only scaled as images,
/// which is instant; the pages are laid out at the new size once, when the pinch ends. It settles on a whole
/// percentage, snapping to 100% when it's close.
final class PinchToZoom: PinchToZooming {
    /// Read when a pinch begins, and given the settled zoom through `setZoom(_:)` when it ends.
    private let zoom: any ViewZoomControlling

    /// True from a pinch's first event until the pages are laid out at the new zoom.
    private(set) var isPinching = false
    private var pinchStart = 1.0
    private var pinchFactor = 1.0
    private var pinchViews: [NSView] = []
    /// Whether each magnified view's layer clipped to its bounds before, to put back when the magnification goes.
    private var clippedBefore: [ObjectIdentifier: Bool] = [:]
    /// Counts pinches, so the end of one doesn't clear `isPinching` while the next has begun.
    private var pinchNumber = 0
    private var monitor: Any?

    init(zoom: any ViewZoomControlling) {
        self.zoom = zoom
    }

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .magnify) { [weak self] event in
            guard let self, let window = event.window else { return event }
            self.pinch(event, in: window)
            return nil
        }
    }

    private func pinch(_ event: NSEvent, in window: NSWindow) {
        let phase: PinchPhase = switch event.phase {
        case .began: .began
        case .ended: .ended
        case .cancelled: .cancelled
        default: .changed
        }
        if !isPinching || phase == .began {
            pinchViews = zoomableViews(in: window.contentView)
        }
        let views = pinchViews
        let factor = handleMagnify(phase: phase, magnification: event.magnification)
        for view in views { magnify(view, to: factor, at: event.locationInWindow) }
    }

    @discardableResult
    func handleMagnify(phase: PinchPhase, magnification: Double) -> Double {
        if !isPinching || phase == .began {
            isPinching = true
            pinchNumber += 1
            pinchStart = zoom.zoom
            pinchFactor = 1
        }
        let lowest = ViewZoomSettings.minimumZoom / pinchStart, highest = ViewZoomSettings.maximumZoom / pinchStart
        pinchFactor = min(max(pinchFactor * (1 + magnification), lowest), highest)
        guard phase == .ended || phase == .cancelled else { return pinchFactor }

        let settled = pinchStart * pinchFactor
        zoom.setZoom(abs(settled - 1) < ViewZoomSettings.pinchSnapToActualSize ? 1 : (settled * 100).rounded() / 100)
        // Undo the magnification once the pages have been laid out at the new size.
        let views = pinchViews
        let number = pinchNumber
        pinchViews = []
        Task {
            await Task.yield()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for view in views { magnify(view, to: 1, at: nil) }
            CATransaction.commit()
            try? await Task.sleep(for: .milliseconds(100))
            if pinchNumber == number { isPinching = false }
        }
        return pinchFactor
    }

    /// The window's web views: its pages.
    private func zoomableViews(in view: NSView?) -> [NSView] {
        guard let view else { return [] }
        if view is WKWebView { return [view] }
        return view.subviews.flatMap(zoomableViews)
    }

    /// Scales what `view` shows around the pinch, within the view's own frame, without changing the view itself (or
    /// WebKit's own zoom), so nothing is left over afterwards. Scaling to 1 removes it.
    private func magnify(_ view: NSView, to factor: Double, at windowPoint: NSPoint?) {
        guard let layer = view.layer else { return }
        let key = ObjectIdentifier(view)
        guard factor != 1, let windowPoint else {
            layer.sublayerTransform = CATransform3DIdentity
            if let clipped = clippedBefore.removeValue(forKey: key) { layer.masksToBounds = clipped }
            return
        }
        // A magnified page stays inside its frame, rather than drawing over the sidebar and the bars.
        if clippedBefore[key] == nil { clippedBefore[key] = layer.masksToBounds }
        layer.masksToBounds = true
        // Scale about the pinch, or the nearest point to it in a page it's not over. The sublayer
        // transform applies about the layer's anchor point.
        var viewPoint = view.convert(windowPoint, from: nil)
        viewPoint.x = min(max(viewPoint.x, view.bounds.minX), view.bounds.maxX)
        viewPoint.y = min(max(viewPoint.y, view.bounds.minY), view.bounds.maxY)
        let point = view.convertToLayer(viewPoint)
        let anchor = CGPoint(x: layer.bounds.minX + layer.anchorPoint.x * layer.bounds.width,
                             y: layer.bounds.minY + layer.anchorPoint.y * layer.bounds.height)
        let (dx, dy) = (point.x - anchor.x, point.y - anchor.y)
        var transform = CATransform3DMakeTranslation(-dx, -dy, 0)
        transform = CATransform3DConcat(transform, CATransform3DMakeScale(factor, factor, 1))
        transform = CATransform3DConcat(transform, CATransform3DMakeTranslation(dx, dy, 0))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.sublayerTransform = transform
        CATransaction.commit()
    }
}
