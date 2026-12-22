import Foundation

/// A slow, obviously correct reading of 16.9, 16.23 and 16.27, written from the clauses alone: what one window's clear
/// runner runs, in order, for the refreshes and actions asked for while the first of them is still running.
///
/// A refresh is a turn of its own, which a refresh asked for while it runs or waits joins (16.9). An action is a turn
/// that holds the action's run and, unless another action waits as the run ends, the refresh after it (16.27), which
/// joins no refresh and which none joins (16.23); a refresh put off runs in the last action's turn. A refresh asked for
/// is not an action. Turns run one at a time, in the order they were asked for.
nonisolated enum RefreshTurnOracle {
    enum Op: Equatable, CustomStringConvertible {
        case refresh
        case approve
        case pass

        var description: String {
            switch self {
            case .refresh: "refresh"
            case .approve: "approve"
            case .pass: "pass"
            }
        }
    }

    private enum Turn: Equatable {
        case refresh
        case action(Op)
    }

    /// Whether `ops`, asked in this order, leave open what 16.9 and 16.23 say: a refresh asked for while an earlier refresh
    /// still runs or waits, with an action asked for after that earlier one. 16.9 says it joins the earlier one, and
    /// "in the order they were asked for" (16.27) doesn't say whether it may run only after the action; the property
    /// test leaves such sequences out rather than enshrine a reading.
    static func isUnambiguous(_ ops: [Op]) -> Bool {
        var turns: [Turn] = []
        for op in ops {
            switch op {
            case .refresh:
                if let index = turns.firstIndex(of: .refresh) {
                    if index != turns.count - 1 { return false }
                } else {
                    turns.append(.refresh)
                }
            case .approve, .pass:
                turns.append(.action(op))
            }
        }
        return true
    }

    /// The arguments of each run, in order, for `ops` asked while the first turn's run is still going.
    static func runs(_ ops: [Op], approve: [String], pass: [String]) -> [[String]] {
        var turns: [Turn] = []
        for op in ops {
            switch op {
            case .refresh:
                if !turns.contains(.refresh) { turns.append(.refresh) }
            case .approve, .pass:
                turns.append(.action(op))
            }
        }
        var runs: [[String]] = []
        let lastAction = turns.lastIndex { if case .action = $0 { true } else { false } }
        for (index, turn) in turns.enumerated() {
            switch turn {
            case .refresh: runs.append(["todo"])
            case .action(let op):
                runs.append(op == .approve ? approve : pass)
                if index == lastAction { runs.append(["todo"]) }
            }
        }
        return runs
    }
}
