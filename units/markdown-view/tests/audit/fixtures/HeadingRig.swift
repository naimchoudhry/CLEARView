import Foundation
import MarkdownViewContract

nonisolated struct HeadingInfo: Decodable, Equatable {
    let id: String
    let text: String
}

extension PageRig {
    /// Every heading (`h1` to `h6`) in `#document`, in document order, with its id and its text.
    func headings() async -> [HeadingInfo] {
        let body = "return [...document.querySelectorAll('#document h1, #document h2, #document h3, #document h4, #document h5, #document h6')].map(h => ({id: h.id, text: h.textContent}));"
        return (try? await value(body, as: [HeadingInfo].self)) ?? []
    }

    /// Polls (up to `timeout` seconds) until the headings' ids are `expected`, without recording an issue; returns the last reading.
    func headings(untilIDs expected: [String], timeout: Double = 3) async -> [HeadingInfo] {
        let deadline = ContinuousClock.now + .milliseconds(Int(timeout * 1000))
        var last = await headings()
        while last.map(\.id) != expected, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(25))
            last = await headings()
        }
        return last
    }

    /// `window.scrollY`, read until two readings 80 ms apart agree (a scroll may animate), or `timeout` seconds pass.
    func settledScrollY(timeout: Double = 3) async -> Double {
        let deadline = ContinuousClock.now + .milliseconds(Int(timeout * 1000))
        var last = (try? await value("return window.scrollY", as: Double.self)) ?? -1
        while ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(80))
            let now = (try? await value("return window.scrollY", as: Double.self)) ?? -1
            if now == last { return now }
            last = now
        }
        return last
    }
}
