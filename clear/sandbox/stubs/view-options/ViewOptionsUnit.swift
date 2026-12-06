// Stub for the auditor's sandbox: satisfies the contract so the evidence compiles. Not the implementation.
import Foundation
import SwiftUI
import ViewOptionsContract

public enum ViewOptionsUnit: ViewOptionsEntryPoint {
    public static func makeZoom(defaults: UserDefaults) -> any ViewZoomControlling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makePinchToZoom(zoom: any ViewZoomControlling) -> any PinchToZooming { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeAppearance(defaults: UserDefaults, apply: @escaping (AppAppearance) -> Void) -> any AppAppearanceControlling { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeZoomButtons(zoom: any ViewZoomControlling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeDarkModeMenu(appearance: any AppAppearanceControlling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeZoomMenuItems(zoom: any ViewZoomControlling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
    public static func makeDarkModeMenuItems(appearance: any AppAppearanceControlling) -> AnyView { fatalError("stub: the auditor's sandbox has no implementation") }
}
