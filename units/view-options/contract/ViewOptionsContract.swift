// clear-contract: view-options
import Foundation
import SwiftUI

// The app-wide zoom and Dark Mode (view-options), as in Markdown Studio.

// MARK: - Zoom

/// The app-wide zoom for every page, the guide and Version History. Stored state: kept in user defaults under `key`
/// as a Double (1.0 = 100%); a missing or non-positive value means 100% (view-options, Requirement 1).
nonisolated public enum ViewZoomSettings {
    public static let key = "ViewZoom"
    public static let defaultZoom = 1.0
    /// The steps Zoom In and Zoom Out move between, smallest first (view-options#1.3).
    public static let levels: [Double] = [0.7, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]
    public static let minimumZoom = 0.7
    public static let maximumZoom = 3.0
    /// A pinch that ends within this distance of 100% (as a fraction: 0.04 is 4 points of percentage) settles on
    /// exactly 100% (view-options#3.4).
    public static let pinchSnapToActualSize = 0.04
}

/// The View menu's zoom items, in order, and their shortcuts, all with ⌘ (view-options#2.5).
nonisolated public enum ZoomCommand: String, CaseIterable, Sendable {
    case zoomIn
    case zoomOut
    case actualSize

    public var title: String {
        switch self {
        case .zoomIn: "Zoom In"
        case .zoomOut: "Zoom Out"
        case .actualSize: "Actual Size"
        }
    }

    public var keyEquivalent: Character {
        switch self {
        case .zoomIn: "+"
        case .zoomOut: "-"
        case .actualSize: "0"
        }
    }

    /// A second key that performs the command with ⌘, with no menu item of its own: "=" for Zoom In (the "+" key
    /// without Shift), nil for the others.
    public var alternateKeyEquivalent: Character? {
        switch self {
        case .zoomIn: "="
        case .zoomOut, .actualSize: nil
        }
    }
}

/// Reads and changes the stored zoom. Observable, so views showing `zoom` update when it changes.
public protocol ViewZoomControlling: AnyObject, Observable {
    /// The stored zoom, or 1.0 when none (or a non-positive value) is stored (view-options#1.2).
    var zoom: Double { get }
    var canZoomIn: Bool { get }
    var canZoomOut: Bool { get }
    /// To the next larger level; at or above the largest, stays at the largest (view-options#2.1).
    func zoomIn()
    /// To the next smaller level; at or below the smallest, stays at the smallest (view-options#2.2).
    func zoomOut()
    /// Back to 100% (view-options#2.3).
    func actualSize()
    /// Stores `zoom` as given, clamped to `minimumZoom`…`maximumZoom` (not rounded or moved to a level). A value that
    /// isn't a number leaves the zoom unchanged (view-options#1.5).
    func setZoom(_ zoom: Double)
    /// The zoom as a whole percentage, such as "125%" (view-options#1.4).
    func percentageText() -> String
}

/// The phase of one trackpad magnify event.
nonisolated public enum PinchPhase: Sendable {
    case began
    case changed
    case ended
    case cancelled
}

/// Pinch to zoom, in every window. While pinching, the window's pages are only magnified as images; the zoom is
/// stored once, when the pinch ends (view-options, Requirement 3).
public protocol PinchToZooming: AnyObject {
    /// True from the first magnify event of a pinch until the pages have been laid out at the new zoom after it ends
    /// (view-options#3.5).
    var isPinching: Bool { get }
    /// Handles one magnify event (`magnification` as `NSEvent.magnification` reports it) and returns the factor the
    /// pages are magnified by now, relative to the zoom when the pinch began. On `.ended` or `.cancelled` it stores
    /// the settled zoom and returns the factor reached (view-options#3.2, #3.4).
    @discardableResult
    func handleMagnify(phase: PinchPhase, magnification: Double) -> Double
    /// Starts handling the trackpad's magnify events in every window (called once, at launch) (view-options#3.1).
    func start()
}

// MARK: - Dark Mode

/// The app's Dark Mode setting, applied to every window. Stored state: the raw value, in user defaults under `key`;
/// a missing or unknown value means `.system` (view-options, Requirement 4).
nonisolated public enum AppAppearance: String, CaseIterable, Identifiable, Sendable {
    case dark
    case system
    case light

    public static let key = "AppAppearance"

    public var id: Self { self }

    /// The menu title.
    public var title: String {
        switch self {
        case .dark: "On"
        case .system: "System Default"
        case .light: "Off"
        }
    }

    /// The toolbar menu's SF Symbol.
    public var symbol: String {
        switch self {
        case .dark: "moon.fill"
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        }
    }
}

/// Reads, stores and applies the Dark Mode setting. Observable, so menus show the current choice.
public protocol AppAppearanceControlling: AnyObject, Observable {
    var appearance: AppAppearance { get }
    /// Stores `appearance` and applies it to the whole app at once (view-options#4.1, #4.2).
    func setAppearance(_ appearance: AppAppearance)
    /// Applies the stored appearance (at launch, before any window or the open panel appears) (view-options#4.3).
    func applyStoredAppearance()
}

// MARK: - Entry point

/// The entry point the evidence and `app/` call: `public enum ViewOptionsUnit: ViewOptionsEntryPoint` in `src/`.
public protocol ViewOptionsEntryPoint {
    /// A zoom stored in `defaults`; zooms made with the same defaults read and change the same zoom.
    static func makeZoom(defaults: UserDefaults) -> any ViewZoomControlling
    /// One for the app. The settled zoom is stored through `zoom.setZoom(_:)`.
    static func makePinchToZoom(zoom: any ViewZoomControlling) -> any PinchToZooming
    /// `apply` sets the whole app's appearance; the app passes one that sets `NSApp.appearance` (nil for System
    /// Default), which also sets the pages' `prefers-color-scheme`.
    static func makeAppearance(defaults: UserDefaults, apply: @escaping (AppAppearance) -> Void)
        -> any AppAppearanceControlling

    /// The toolbar's Zoom Out / Zoom In control group (view-options#2.6).
    static func makeZoomButtons(zoom: any ViewZoomControlling) -> AnyView
    /// The toolbar's Dark Mode menu (view-options#4.4).
    static func makeDarkModeMenu(appearance: any AppAppearanceControlling) -> AnyView
    /// View menu: Zoom In, Zoom Out, Actual Size (view-options#2.5).
    static func makeZoomMenuItems(zoom: any ViewZoomControlling) -> AnyView
    /// View menu: the Dark Mode submenu (view-options#4.5).
    static func makeDarkModeMenuItems(appearance: any AppAppearanceControlling) -> AnyView
}
