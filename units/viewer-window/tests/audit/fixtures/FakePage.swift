import Foundation
import MarkdownViewContract

/// A page under the test's control, as the window's find bar uses it (`MarkdownFinding`): records each call in order,
/// answers `find` from `matchCount` and `selectMatch` as the real page does (an index with no match changes nothing),
/// reports each answer through `onResult` before returning (as the real page does, markdown-view#6.11), and can hold
/// every call back until the test releases it.
final class FakePage: MarkdownFinding {
    enum Call: Equatable {
        case show(MarkdownDocument)
        case find(MarkdownFindSearch?)
        case selectMatch(Int)
    }

    private(set) var calls: [Call] = []
    /// How many matches a search finds.
    var matchCount: (MarkdownFindSearch) -> Int = { _ in 0 }
    /// The current match a `find` that has matches comes to (nil: none).
    var currentOnFind: Int? = 0
    /// An error a `find` comes to instead of matches.
    var errorFor: (MarkdownFindSearch) -> String? = { _ in nil }
    /// Told each result, as the page's `onFindResult` is.
    var onResult: ((MarkdownFindResult) -> Void)?
    private(set) var result = MarkdownFindResult.none
    private var active: MarkdownFindSearch?
    private var holding = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    func matches(_ count: Int, current: Int? = 0) {
        matchCount = { _ in count }
        currentOnFind = current
    }

    func holdCalls() { holding = true }

    func releaseCalls() {
        holding = false
        let resumed = waiting
        waiting = []
        for continuation in resumed { continuation.resume() }
    }

    func resetCalls() { calls = [] }

    var findCalls: [MarkdownFindSearch?] { calls.compactMap { if case .find(let s) = $0 { .some(s) } else { nil } } }
    var selectCalls: [Int] { calls.compactMap { if case .selectMatch(let i) = $0 { i } else { nil } } }
    var showCalls: [MarkdownDocument] { calls.compactMap { if case .show(let d) = $0 { d } else { nil } } }
    var callsWithoutShow: [Call] { calls.filter { if case .show = $0 { false } else { true } } }

    private func gate() async {
        if holding {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                waiting.append(continuation)
            }
        }
    }

    private func report(_ new: MarkdownFindResult) -> MarkdownFindResult {
        result = new
        onResult?(new)
        return new
    }

    func show(_ document: MarkdownDocument) async {
        calls.append(.show(document))
        await gate()
    }

    func find(_ search: MarkdownFindSearch?) async -> MarkdownFindResult {
        calls.append(.find(search))
        await gate()
        guard let search, !search.query.isEmpty else {
            active = nil
            return report(.none)
        }
        active = search
        if let error = errorFor(search) {
            return report(MarkdownFindResult(count: 0, current: nil, error: error))
        }
        let count = matchCount(search)
        return report(MarkdownFindResult(count: count, current: count > 0 ? currentOnFind : nil, error: nil))
    }

    func selectMatch(_ index: Int) async -> MarkdownFindResult {
        calls.append(.selectMatch(index))
        await gate()
        if active != nil, result.error == nil, (0..<result.count).contains(index) {
            return report(MarkdownFindResult(count: result.count, current: index, error: nil))
        }
        return report(result)
    }
}
