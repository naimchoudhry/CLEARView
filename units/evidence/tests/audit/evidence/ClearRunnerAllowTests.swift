import Foundation
import Testing
import EvidenceContract
import Evidence

/// Requirement 7.1: the folders the person allows.
@Suite("evidence#7.1")
struct ClearRunnerAllowTests {
    static let key = "ClearAllowedFolders"

    /// What the defaults hold under the key, as paths: a list of strings (the clause says "their paths").
    func stored(_ defaults: UserDefaults) -> [String]? { defaults.stringArray(forKey: Self.key) }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: example: a folder is allowed once allowed, a new runner with the same defaults allows the same, and stopping ends it for both")
    func exampleAllowAndStop() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let p = scratch.folder("P"), sub = scratch.folder("P/sub"), p2 = scratch.folder("P2")
        let runner = box.runner()
        #expect(!runner.isAllowed(p), "clause 7.1: expected a runner made with empty defaults not to allow \(p.path), but it does")
        runner.setAllowed(true, for: p)
        #expect(runner.isAllowed(p), "clause 7.1: expected the folder allowed after allowing it, but it isn't")
        let later = box.runner()
        #expect(later.isAllowed(p), "clause 7.1: expected a runner made later with the same defaults to allow the folder, but it doesn't")
        for (label, url) in [("a folder inside it", sub), ("the folder around it", scratch.root), ("a folder whose path only starts the same", p2)] {
            #expect(!later.isAllowed(url), "clause 7.1: expected \(label) not allowed, but it is")
            #expect(!runner.isAllowed(url), "clause 7.1: expected \(label) not allowed (first runner), but it is")
        }
        runner.setAllowed(false, for: p)
        #expect(!runner.isAllowed(p), "clause 7.1: expected the folder not allowed after stopping it (first runner), but it is")
        #expect(!later.isAllowed(p), "clause 7.1: expected the folder not allowed after stopping it (second runner), but it is")
        #expect(!box.runner().isAllowed(p), "clause 7.1: expected a third runner not to allow the stopped folder, but it does")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: example: a link to an allowed folder allows it, and ClearAllowedFolders holds its path with links resolved")
    func exampleLink() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let p = scratch.folder("P")
        scratch.link("L", to: p)
        let runner = box.runner()
        runner.setAllowed(true, for: scratch.url("L"))
        #expect(runner.isAllowed(p), "clause 7.1: expected the folder allowed after allowing a link to it, but it isn't")
        #expect(runner.isAllowed(scratch.url("L")), "clause 7.1: expected the link allowed after allowing it, but it isn't")
        let want = realPath(p.path)
        #expect(stored(box.defaults) == [want], "clause 7.1: expected \(Self.key) to hold [\(want)], got \(String(describing: box.defaults.object(forKey: Self.key)))")
        #expect(box.runner().isAllowed(p), "clause 7.1: expected a later runner to allow the folder, but it doesn't")
        // Allowing the folder itself afterwards adds nothing; stopping through the link stops the folder.
        runner.setAllowed(true, for: p)
        #expect(stored(box.defaults) == [want], "clause 7.1: expected the same folder allowed twice to be kept once as [\(want)], got \(String(describing: box.defaults.object(forKey: Self.key)))")
        runner.setAllowed(false, for: scratch.url("L"))
        #expect(!runner.isAllowed(p), "clause 7.1: expected the folder not allowed after stopping its link, but it is")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: the paths are kept with links resolved and no / at the end, however the folder is written")
    func storedForm() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let a = scratch.folder("a"), b = scratch.folder("b/deeper")
        let runner = box.runner()
        runner.setAllowed(true, for: URL(fileURLWithPath: a.path + "/", isDirectory: true))
        runner.setAllowed(true, for: URL(fileURLWithPath: b.path + "/../deeper"))
        let paths = stored(box.defaults) ?? []
        #expect(Set(paths) == [realPath(a.path), realPath(b.path)], "clause 7.1: expected \(Set([realPath(a.path), realPath(b.path)])), got \(paths)")
        #expect(paths.allSatisfy { !$0.hasSuffix("/") }, "clause 7.1: expected no path to end in /, got \(paths)")
        #expect(runner.isAllowed(a) && runner.isAllowed(URL(fileURLWithPath: a.path + "/", isDirectory: true)), "clause 7.1: expected a folder allowed however its path is written, but it isn't")
        #expect(runner.isAllowed(URL(fileURLWithPath: b.path + "/../deeper")), "clause 7.1: expected a folder allowed through a path with .., but it isn't")
        // A path that starts the same isn't the folder: a/ and a-b.
        let ab = scratch.folder("a-b"), aSub = scratch.folder("a/b")
        #expect(!runner.isAllowed(ab) && !runner.isAllowed(aSub), "clause 7.1: expected neither a-b nor a/b allowed by allowing a, but one is")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: must not allow a folder inside or around an allowed one, or one whose path only starts the same")
    func mustNotAllowNearby() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let p = scratch.folder("P/in/deep")
        let top = scratch.url("P")
        let near = ["P2", "Px", "P-1", "P.bak", "PP"].map { scratch.folder($0) }
        let sibling = scratch.folder("Q")
        scratch.link("inside-link", to: scratch.url("P/in"))
        scratch.link("around-link", to: scratch.root)
        let runner = box.runner()
        runner.setAllowed(true, for: top)
        var others: [(String, URL)] = [("a folder inside it", scratch.url("P/in")), ("a folder two levels inside it", p), ("the folder around it", scratch.root),
                                       ("a sibling", sibling), ("a link to a folder inside it", scratch.url("inside-link")),
                                       ("a link to the folder around it", scratch.url("around-link")), ("the root", URL(fileURLWithPath: "/"))]
        for url in near { others.append(("the folder \(url.lastPathComponent), whose name starts like it", url)) }
        for (label, url) in others {
            #expect(!runner.isAllowed(url), "clause 7.1: expected \(label) (\(url.path)) not allowed with only \(top.path) allowed, but it is")
            #expect(!box.runner().isAllowed(url), "clause 7.1: expected \(label) not allowed for a later runner, but it is")
        }
        // Allowing an inner folder doesn't allow the outer one or the siblings.
        let inner = TestDefaults(), innerRunner = inner.runner()
        innerRunner.setAllowed(true, for: p)
        #expect(!innerRunner.isAllowed(scratch.url("P/in")) && !innerRunner.isAllowed(top) && !innerRunner.isAllowed(scratch.root),
                "clause 7.1: expected the folders around an allowed folder not allowed, but one is")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: allowed folders are kept in the defaults a runner is made with and nowhere else")
    func keptInItsOwnDefaults() async throws {
        let scratch = Scratch(), one = TestDefaults(), two = TestDefaults()
        let p = scratch.folder("P"), q = scratch.folder("Q")
        let standardBefore = UserDefaults.standard.object(forKey: Self.key) as? [String]
        let first = one.runner(), second = two.runner()
        first.setAllowed(true, for: p)
        second.setAllowed(true, for: q)
        #expect(first.isAllowed(p) && !first.isAllowed(q), "clause 7.1: expected the first runner to allow only P, but it allows P: \(first.isAllowed(p)), Q: \(first.isAllowed(q))")
        #expect(second.isAllowed(q) && !second.isAllowed(p), "clause 7.1: expected the second runner to allow only Q, but it allows Q: \(second.isAllowed(q)), P: \(second.isAllowed(p))")
        #expect(stored(one.defaults) == [realPath(p.path)], "clause 7.1: expected the first defaults to hold P only, got \(String(describing: one.defaults.object(forKey: Self.key)))")
        #expect(stored(two.defaults) == [realPath(q.path)], "clause 7.1: expected the second defaults to hold Q only, got \(String(describing: two.defaults.object(forKey: Self.key)))")
        let standardAfter = UserDefaults.standard.object(forKey: Self.key) as? [String]
        #expect(standardAfter == standardBefore, "clause 7.1: expected the standard defaults not to change, was \(String(describing: standardBefore)), now \(String(describing: standardAfter))")
        // A runner made from defaults that already hold a folder allows it.
        let seeded = TestDefaults()
        seeded.defaults.set([realPath(p.path)], forKey: Self.key)
        #expect(seeded.runner().isAllowed(p), "clause 7.1: expected a runner made with defaults that hold \(realPath(p.path)) to allow it, but it doesn't")
        #expect(!seeded.runner().isAllowed(q), "clause 7.1: expected a runner made with defaults that hold P not to allow Q, but it does")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: stopping one folder leaves the others; allowing twice then stopping once stops it; stopping what was never allowed changes nothing")
    func stopAndRepeat() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let a = scratch.folder("a"), b = scratch.folder("b"), c = scratch.folder("c")
        let runner = box.runner()
        runner.setAllowed(true, for: a)
        runner.setAllowed(true, for: b)
        runner.setAllowed(true, for: a)
        runner.setAllowed(false, for: c)
        #expect(runner.isAllowed(a) && runner.isAllowed(b) && !runner.isAllowed(c), "clause 7.1: expected a and b allowed and c not, got a: \(runner.isAllowed(a)), b: \(runner.isAllowed(b)), c: \(runner.isAllowed(c))")
        runner.setAllowed(false, for: a)
        #expect(!runner.isAllowed(a) && runner.isAllowed(b), "clause 7.1: expected a stopped (allowed twice, stopped once) and b still allowed, got a: \(runner.isAllowed(a)), b: \(runner.isAllowed(b))")
        let later = box.runner()
        #expect(!later.isAllowed(a) && later.isAllowed(b), "clause 7.1: expected a later runner to allow b only, got a: \(later.isAllowed(a)), b: \(later.isAllowed(b))")
        runner.setAllowed(true, for: a)
        #expect(later.isAllowed(a), "clause 7.1: expected a folder allowed again after stopping to be allowed, for both runners, but a later runner doesn't allow it")
    }

    // clear-clause: evidence#7.1
    @Test("evidence#7.1: property: after any run of allowing and stopping, a folder is allowed exactly when it was allowed and not since stopped, for old and new runners")
    func propertyAllowed() async throws {
        let scratch = Scratch(), box = TestDefaults()
        let names = ["a", "a/b", "a/b/c", "a2", "ab", "d", "d/e", "f", "f/g/h", "x y", "é"]
        var urls = names.map { scratch.folder($0) }
        scratch.link("link-a", to: scratch.url("a"))
        scratch.link("link-ab", to: scratch.url("a/b"))
        scratch.link("link-d", to: scratch.url("d"))
        urls += [scratch.url("link-a"), scratch.url("link-ab"), scratch.url("link-d")]
        var rng = seededGenerator(71)
        let seed = rng.seed
        var model = Set<String>()
        var runner = box.runner()
        var allowedSeen = 0
        for step in 0..<300 {
            let url = rng.pick(urls)
            // Every third step allows, so that at least 100 allowed checks are seen whatever the seed.
            let allow = step % 3 == 0 ? true : rng.chance(55)
            if allow { model.insert(realPath(url.path)) } else { model.remove(realPath(url.path)) }
            runner.setAllowed(allow, for: url)
            if rng.chance(15) { runner = box.runner() }
            let other = box.runner()
            for check in urls {
                let want = model.contains(realPath(check.path))
                if want { allowedSeen += 1 }
                #expect(runner.isAllowed(check) == want, "clause 7.1 (seed \(seed), step \(step)): expected \(check.path) allowed: \(want), got \(!want) after \(allow ? "allowing" : "stopping") \(url.path)")
                #expect(other.isAllowed(check) == want, "clause 7.1 (seed \(seed), step \(step)): expected a new runner to have \(check.path) allowed: \(want), got \(!want)")
            }
        }
        #expect(allowedSeen >= 100, "instrument fault (seed \(seed)): only \(allowedSeen) allowed checks")
        let paths = stored(box.defaults) ?? []
        #expect(Set(paths) == model && paths.count == Set(paths).count, "clause 7.1 (seed \(seed)): expected \(Self.key) to hold \(model.sorted()) once each, got \(paths)")
    }
}
