import Foundation
import Testing
import ViewerWindow
import ViewerWindowContract

// viewer-window#7.7: besides the entitlements file (TitleAndAppTests), the Xcode project signs the app with that file and turns
// the App Sandbox on by no build setting. Runs only in the repository, where `CLEARView.xcodeproj` sits beside `Support`.

// clear-clause: viewer-window#7.7
@Test("viewer-window#7.7: the app target signs with Support/CLEARView.entitlements in Debug and Release, and no build setting turns the App Sandbox on")
func projectSigningAndSandboxSetting() throws {
    var dir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    var project: URL?
    for _ in 0..<10 {
        let candidate = dir.appendingPathComponent("CLEARView.xcodeproj/project.pbxproj")
        if FileManager.default.fileExists(atPath: candidate.path), FileManager.default.fileExists(atPath: dir.appendingPathComponent("Support/CLEARView.entitlements").path) {
            project = candidate
            break
        }
        dir = dir.deletingLastPathComponent()
    }
    guard let project else {
        Issue.record("clause 7.7: CLEARView.xcodeproj/project.pbxproj not found beside Support/ above \(#filePath)")
        return
    }
    let data = try Data(contentsOf: project)
    guard let root = (try PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any],
          let objects = root["objects"] as? [String: [String: Any]] else {
        Issue.record("clause 7.7: expected the project file to be a property list with an objects dictionary")
        return
    }
    func settings(_ id: String) -> [String: Any] { (objects[id]?["buildSettings"] as? [String: Any]) ?? [:] }
    func name(_ id: String) -> String? { objects[id]?["name"] as? String }

    // The app target's two build configurations.
    let apps = objects.filter { ($0.value["isa"] as? String) == "PBXNativeTarget" && ($0.value["productType"] as? String) == "com.apple.product-type.application" }
    #expect(!apps.isEmpty, "clause 7.7: expected an application target in the project, got none")
    for (targetID, target) in apps {
        guard let listID = target["buildConfigurationList"] as? String, let ids = objects[listID]?["buildConfigurations"] as? [String] else {
            Issue.record("clause 7.7: expected the application target \(targetID) to have a list of build configurations")
            continue
        }
        let names = Set(ids.compactMap(name))
        #expect(names.isSuperset(of: ["Debug", "Release"]), "clause 7.7: expected the app target to have the configurations Debug and Release, got \(names.sorted())")
        for id in ids where ["Debug", "Release"].contains(name(id) ?? "") {
            let value = settings(id)["CODE_SIGN_ENTITLEMENTS"] as? String
            #expect(value == "Support/CLEARView.entitlements", "clause 7.7: expected \(name(id) ?? "?") to sign with Support/CLEARView.entitlements (CODE_SIGN_ENTITLEMENTS), got \(describe(value as Any))")
        }
    }

    // No build configuration anywhere (project or target, with or without a condition) turns the App Sandbox on.
    for (id, object) in objects where (object["isa"] as? String) == "XCBuildConfiguration" {
        for (key, value) in settings(id) where key == "ENABLE_APP_SANDBOX" || key.hasPrefix("ENABLE_APP_SANDBOX[") {
            let text = "\(value)".uppercased()
            #expect(!["YES", "TRUE", "1"].contains(text), "clause 7.7: expected no build setting to turn the App Sandbox on, but \(name(id) ?? id) has \(key) = \(value)")
        }
    }
}
