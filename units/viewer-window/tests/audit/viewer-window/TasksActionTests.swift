import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract
import ProjectFilesContract
import EvidenceContract

// Requirement 16, clauses 16.25 and 16.26: the titles of a task's action buttons (16.25), and what the Viewer asks before
// it runs an action (16.26): the confirmation and the command line it shows. Where the buttons and menu items are, and how
// the sheet looks and behaves, is for a hand check: the contract gives the words, not the views.

private let approve = TaskSample.approve, pass = TaskSample.pass, fail = TaskSample.fail
private let knownKinds: [EvidenceTaskActionKind] = [.approve, .pass, .fail, .renew, .sign, .run]
private let knownWords = ["approve", "pass", "fail", "renew", "sign", "run"]

// MARK: 16.25

// clear-clause: viewer-window#16.25
@Test("viewer-window#16.25: example: taskActionTitle gives Approve…, Passed…, Failed…, Renew…, Sign… and Run…, and nil for another kind")
func actionTitleExamples() {
    let expected: [(EvidenceTaskActionKind, String?)] = [
        (.approve, "Approve…"), (.pass, "Passed…"), (.fail, "Failed…"), (.renew, "Renew…"), (.sign, "Sign…"), (.run, "Run…"), (.other("lint"), nil),
    ]
    for (kind, title) in expected {
        let actual = ViewerWindowUnit.taskActionTitle(kind)
        #expect(actual == title, "clause 16.25: taskActionTitle(\(kind)): expected \(describe(title as Any)), got \(describe(actual as Any))")
    }
}

// clear-clause: viewer-window#16.25
@Test("viewer-window#16.25: property: an action of a kind the app doesn't know has no title, and the others agree with the clause's list")
func actionTitleProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1611)
    for round in 0..<100 {
        var word = EvidenceSample.randomWord(&rng, letters: "abcdefghijklmnopqrstuvwxyz0123456789-_ ")
        if knownWords.contains(word) { word += "x" }
        let unknown = ViewerWindowUnit.taskActionTitle(.other(word))
        #expect(unknown == nil, "clause 16.25: round \(round): kind .other(\"\(word)\"): expected nil, got \(describe(unknown as Any)) \(seedNote(rng))")
    }
    for kind in knownKinds {
        let actual = ViewerWindowUnit.taskActionTitle(kind)
        #expect(actual == TaskActionOracle.title(kind), "clause 16.25: taskActionTitle(\(kind)): expected \(describe(TaskActionOracle.title(kind) as Any)), got \(describe(actual as Any))")
    }
}

// clear-clause: viewer-window#16.25
// clear-needs: app
@Test("viewer-window#16.25: in the running app Approve…, Passed… and Renew… are filled in green, Failed… in red, Sign… in the accent colour, and Run… is plain",
      .disabled("NOT RUN: needs app (contract gap: the buttons' colours are the view's; the contract gives only their titles): in a demo CLEAR project whose list holds a Gate 1 task, a hand check, a renewal (a backward check's finding that clears lapsed hand checks), a process delta to sign and a report, choose Tasks: Approve… on the Gate 1 task, Passed… on the hand check and Renew… on the renewal are filled in green with their text readable, Failed… is filled in red, Sign… on the process delta is filled in the accent colour (7.4: coral, #D97757 in the light appearance and #E08A6D in the dark one), and Run… on the report is the plain bordered button, not filled; the colours hold in both the light and the dark appearance, and on a selected row (16.7); zoom on a screenshot and compare each button's fill with the system green and red and with the accent colour's values"))
func actionButtonColours() {}

// clear-clause: viewer-window#16.25
// clear-needs: app
@Test("viewer-window#16.25: in the running app a task shows a button for each of its actions under its command, and the same items in its shortcut menu after Copy Command",
      .disabled("NOT RUN: needs app: in a demo CLEAR project whose list holds a Gate 1 task, a hand check, a renewal, a process delta to sign, a report and a findings task, choose Tasks: the Gate 1 task shows Approve… under its command, filled in green, the hand check Passed… filled in green and Failed… filled in red, in that order, the renewal Renew… filled in green, the process delta Sign… filled in the accent colour (coral) and the report Run… plain (not filled), and the findings task none; each task's shortcut menu (right-click) holds the same items after Copy Command; a task with an action of another kind shows neither a button nor a menu item for it; while one of a task's actions runs or waits (16.27) the task shows none of them, in its row or in its menu"))
func actionButtonsInRunningApp() {}

// MARK: 16.26

private let folder = "P"

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskConfirmation of the approve action gives the task's what as the title, the command, the text, the button Approve and no note")
func confirmationApproveExample() {
    let task = TaskSample.task("g", .person, .gate1, what: "Gate 1 for CV-1 (a), as spec", actions: [approve])
    let actual = ViewerWindowUnit.taskConfirmation(approve, of: task, inFolder: "P")
    let expected = ViewerTaskConfirmation(title: "Gate 1 for CV-1 (a), as spec",
                                          text: "CLEARView will run this in P. It records your approval.",
                                          command: "clear/bin/clear approve CV-1 --spec a --as spec --gate 1",
                                          confirmTitle: "Approve", note: nil)
    #expect(actual == expected, "clause 16.26: expected \(describe(expected)), got \(describe(actual))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskConfirmation of the pass action gives its command without the note, the button Record Pass and the note")
func confirmationPassExample() {
    let task = TaskSample.task("h", .person, .handCheck, what: "Hand check a#1.1", actions: [pass])
    let actual = ViewerWindowUnit.taskConfirmation(pass, of: task, inFolder: "P")
    #expect(actual.command == "clear/bin/clear handcheck a#1.1 --result pass --note", "clause 16.26: expected the command \"clear/bin/clear handcheck a#1.1 --result pass --note\", got \"\(actual.command)\"")
    #expect(actual.confirmTitle == "Record Pass", "clause 16.26: expected the button \"Record Pass\", got \"\(actual.confirmTitle)\"")
    #expect(actual.note == "Checked by hand in the running app", "clause 16.26: expected the note \"Checked by hand in the running app\", got \(describe(actual.note as Any))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: taskConfirmation gives each known kind's text and confirming button, with the folder's name in the text, and an empty note stays an empty note")
func confirmationKinds() {
    let actions = [approve, pass, fail, TaskSample.renew, TaskSample.sign, TaskSample.run]
    for action in actions {
        let task = TaskSample.task("t", .person, .gate1, what: "What of \(action.kind)", actions: [action])
        let actual = ViewerWindowUnit.taskConfirmation(action, of: task, inFolder: "My Project")
        guard let expected = TaskActionOracle.confirmation(action, what: task.what, why: task.why, folder: "My Project") else {
            Issue.record("instrument fault: the oracle has no confirmation for \(action.kind)")
            continue
        }
        #expect(actual == expected, "clause 16.26: \(action.kind): expected \(describe(expected)), got \(describe(actual))")
    }
    let failure = ViewerWindowUnit.taskConfirmation(fail, of: TaskSample.checkTask, inFolder: "P")
    #expect(failure.note == "", "clause 16.26: the fail action's note is empty: expected an empty note field (\"\"), got \(describe(failure.note as Any))")
    #expect(failure.confirmTitle == "Record Failure", "clause 16.26: expected the button \"Record Failure\", got \"\(failure.confirmTitle)\"")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskConfirmation of the pass action with times has a text ending with what it says about the times; its command and button are as without")
func confirmationPassWithTimesExample() {
    let task = TaskSample.task("h", .person, .handCheck, what: "Hand check a#1.1", actions: [TaskSample.timedPass])
    let actual = ViewerWindowUnit.taskConfirmation(TaskSample.timedPass, of: task, inFolder: "F")
    let text = "CLEARView will run this in F, with your note after it. It records that the hand check passed. It also records, in UTC, when this sheet appeared and when you confirm it."
    #expect(actual.text == text, "clause 16.26: expected the text \(describe(text)), got \(describe(actual.text))")
    #expect(actual.command == "clear/bin/clear handcheck a#1.1 --result pass --note", "clause 16.26: expected the command without note or times, got \"\(actual.command)\"")
    #expect(actual.confirmTitle == "Record Pass", "clause 16.26: expected the button \"Record Pass\", got \"\(actual.confirmTitle)\"")
    #expect(actual.note == "Checked by hand in the running app", "clause 16.26: expected the note \"Checked by hand in the running app\", got \(describe(actual.note as Any))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: taskConfirmation of the renew action gives the task's what as the title, the command, the text, the button Renew, no note and no detail")
func confirmationRenewExample() {
    let task = TaskSample.task("r", .person, .handCheck, what: "Renew 3 hand checks of a", actions: [TaskSample.renew])
    let actual = ViewerWindowUnit.taskConfirmation(TaskSample.renew, of: task, inFolder: "P")
    let expected = ViewerTaskConfirmation(title: "Renew 3 hand checks of a",
                                          text: "CLEARView will run this in P. It renews, with one record, the hand checks that the finding named in the command clears.",
                                          command: "clear/bin/clear renew a --finding specs/a/findings/CV-1.md",
                                          confirmTitle: "Renew", note: nil)
    #expect(actual == expected, "clause 16.26: expected \(describe(expected)), got \(describe(actual))")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: each known kind's text ends with the sentence about the times for an action with times, and holds none of it for one without")
func confirmationTimesSentence() {
    let sentence = " It also records, in UTC, when this sheet appeared and when you confirm it."
    for kind in knownKinds {
        for times in [true, false] {
            let action = EvidenceTaskAction(kind: kind, arguments: ["x"], note: nil, times: times)
            let task = TaskSample.task("t", actions: [action])
            let text = ViewerWindowUnit.taskConfirmation(action, of: task, inFolder: "P").text
            #expect(text.hasSuffix(sentence) == times, "clause 16.26: \(kind), times \(times): expected the sentence \(times ? "at the end" : "absent"), got \(describe(text))")
            #expect(text.contains("in UTC") == times, "clause 16.26: \(kind), times \(times): got \(describe(text))")
        }
    }
}

private func randomArgument(_ rng: inout SplitMix64) -> String {
    let alphabets = [
        "abcxyzABCXYZ0189",                     // plain letters and digits
        "@%+=:,./#_-",                          // plain punctuation, and the two that can't start a word
        " \t\n'\"\\$`&|;<>()*?[]{}~!^",         // what a shell reads specially
        "éüñ日本😀",                              // not ASCII
        "abc-def_1.2/x",                        // a plain, path-like word
    ]
    switch Int.random(in: 0..<6, using: &rng) {
    case 0: return ""
    case 1: return ["#", "=", "'", "#1", "=x", "x=1", "a#b", "a'b", "''", "-", "--note", "a b"].randomElement(using: &rng)!
    default:
        let characters = alphabets.randomElement(using: &rng)!.map { $0 }
        let mixed = (0..<Int.random(in: 1...8, using: &rng)).map { _ in
            Bool.random(using: &rng) ? characters.randomElement(using: &rng)! : alphabets[0].randomElement(using: &rng)!
        }
        return String(mixed)
    }
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: property: taskConfirmation of generated actions agrees with the clause's titles, texts and command line")
func confirmationProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 1612)
    for round in 0..<100 {
        let kind = knownKinds.randomElement(using: &rng)!
        let arguments = (0..<Int.random(in: 0...6, using: &rng)).map { _ in randomArgument(&rng) }
        let note: String? = Bool.random(using: &rng) ? randomArgument(&rng) : nil
        let action = EvidenceTaskAction(kind: kind, arguments: arguments, note: note, times: Bool.random(using: &rng))
        let what = "what " + randomArgument(&rng)
        let name = randomArgument(&rng)
        let task = TaskSample.task("t\(round)", .person, .gate1, what: what, actions: [action])
        let actual = ViewerWindowUnit.taskConfirmation(action, of: task, inFolder: name)
        let expected = TaskActionOracle.confirmation(action, what: what, why: task.why, folder: name)!
        #expect(actual == expected, "clause 16.26: round \(round): \(action): expected \(describe(expected)), got \(describe(actual)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: clearCommandLine quotes words that hold a space or a quote, and the empty word")
func commandLineExampleQuotes() {
    let actual = ViewerWindowUnit.clearCommandLine(["note", "two words", "it's", ""])
    let expected = "clear/bin/clear note 'two words' 'it'\\''s' ''"
    #expect(actual == expected, "clause 16.26: expected \(expected), got \(actual)")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: example: clearCommandLine quotes a word that starts with # or = or holds a character that isn't ASCII, and no other of these")
func commandLineExampleStarts() {
    let actual = ViewerWindowUnit.clearCommandLine(["a#1.1", "#1", "=x", "x=1", "é"])
    let expected = "clear/bin/clear a#1.1 '#1' '=x' x=1 'é'"
    #expect(actual == expected, "clause 16.26: expected \(expected), got \(actual)")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: clearCommandLine at the edges of the rule: no arguments, each character alone, and the first character of a word")
func commandLineEdges() {
    #expect(ViewerWindowUnit.clearCommandLine([]) == "clear/bin/clear", "clause 16.26: no arguments: expected \"clear/bin/clear\", got \"\(ViewerWindowUnit.clearCommandLine([]))\"")
    // Every character the rule allows is written as it is, alone, except # and = (which can't start a word).
    let allowed = Array("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@%+:,./_-")
    for c in allowed {
        let actual = ViewerWindowUnit.clearCommandLine([String(c)])
        #expect(actual == "clear/bin/clear \(c)", "clause 16.26: the word \"\(c)\": expected it unquoted, got \(actual)")
    }
    for c in ["#", "="] {
        let alone = ViewerWindowUnit.clearCommandLine([c])
        #expect(alone == "clear/bin/clear '\(c)'", "clause 16.26: the word \"\(c)\": expected it quoted, got \(alone)")
        let inside = ViewerWindowUnit.clearCommandLine(["a\(c)b", "a\(c)"])
        #expect(inside == "clear/bin/clear a\(c)b a\(c)", "clause 16.26: words holding \"\(c)\" but not starting with it: expected them unquoted, got \(inside)")
    }
    // Characters of ASCII that the rule doesn't list, and the quote, are quoted.
    for c in Array(" \t\n!\"$&'()*;<>?[\\]^`{|}~") {
        let actual = ViewerWindowUnit.clearCommandLine(["a\(c)b"])
        let expected = TaskActionOracle.commandLine(["a\(c)b"])
        #expect(actual == expected, "clause 16.26: the word a\(describe(String(c)))b: expected \(expected), got \(actual)")
        #expect(actual.contains("'"), "clause 16.26: the word a\(describe(String(c)))b: expected it quoted, got \(actual)")
    }
    let quoteOnly = ViewerWindowUnit.clearCommandLine(["'"])
    #expect(quoteOnly == "clear/bin/clear ''\\'''", "clause 16.26: the word ': expected ''\\''', got \(quoteOnly)")
}

// clear-clause: viewer-window#16.26
@Test("viewer-window#16.26: property: clearCommandLine agrees with the clause's quoting rule, and a shell would read the words back")
func commandLineProperty() {
    var rng = SplitMix64.fromEnvironment(offset: 16120)
    for round in 0..<200 {
        let arguments = (0..<Int.random(in: 0...6, using: &rng)).map { _ in randomArgument(&rng) }
        let actual = ViewerWindowUnit.clearCommandLine(arguments)
        let expected = TaskActionOracle.commandLine(arguments)
        #expect(actual == expected, "clause 16.26: round \(round): arguments \(arguments): expected \(describe(expected)), got \(describe(actual)) \(seedNote(rng))")
        let words = TaskActionOracle.shellWords(actual)
        #expect(words == ["clear/bin/clear"] + arguments, "clause 16.26: round \(round): arguments \(arguments): a shell reads \(describe(words as Any)) from \(describe(actual)) \(seedNote(rng))")
    }
}

// clear-clause: viewer-window#16.26
// clear-needs: app
@Test("viewer-window#16.26: in the running app the sheet's confirming button is green for approve, pass and renew and red for fail, as 16.25 colours their buttons, and otherwise in the accent colour",
      .disabled("NOT RUN: needs app (contract gap: the sheet and its buttons' colours are the view's; taskConfirmation gives only their titles): in a demo CLEAR project, click Approve… on a Gate 1 task: the sheet's Approve button is filled in green; click Passed… on a hand check and type a note: Record Pass is filled in green; click Renew… on a renewal: Renew is filled in green; click Failed… and type a note: Record Failure is filled in red, and while it is disabled (empty note) it shows dimmed; click Sign… on a process delta and Run… on a report: the sheet's Sign and Run buttons are the default button in the accent colour (coral, #D97757 in the light appearance and #E08A6D in the dark one), neither green nor red; Cancel is plain"))
func confirmationButtonColours() {}

// clear-clause: viewer-window#16.26
// clear-needs: app
@Test("viewer-window#16.26: in the running app an action's button asks first, in a sheet with the title, text and command, a note field for an action with a note, and the buttons Cancel and the confirming one",
      .disabled("NOT RUN: needs app (contract gap: the model has no sheet state and no rule for whether the confirming button is enabled; both are the view's): in a demo CLEAR project, click Approve… on a Gate 1 task: a sheet shows the task's what as its title, \"CLEARView will run this in <the folder's name>. It records your approval.\", and the exact command in a monospaced font, with the buttons Cancel and Approve, Approve the default and filled in green; Sign and Run are the default button in the accent colour; click Renew… on a renewal: the sheet shows the task's what, \"CLEARView will run this in <the folder's name>. It renews, with one record, the hand checks that the finding named in the command clears.\", the command, and the buttons Cancel and Renew, in green; Cancel closes the sheet, nothing runs and the task is as it was; click Failed… on a hand check: the sheet holds an empty note field, and Record Failure, filled in red, is disabled while the field holds nothing but white space (empty, or only spaces, tabs or a pasted blank line) or more than one line (paste two lines to see it), and enabled once a line with some text is typed; click Passed…: the note field holds the note the list gives (empty from CLEAR 0.8's command), Record Pass, in green, is disabled until a line of text is typed, is the default, and Return in the field records it; the text of a hand check's sheet (Passed… and Failed…) ends \"It also records, in UTC, when this sheet appeared and when you confirm it.\", and that of Approve… and Renew… doesn't; the same sheet shows from the item of the task's shortcut menu; confirming carries the action out (16.27)"))
func confirmationSheetInRunningApp() {}
