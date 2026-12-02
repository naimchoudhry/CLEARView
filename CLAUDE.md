# CLEARView

For any work in this repository, follow clear/rules.md. Run clear/bin/clear status before relying on a spec.

## Keep the docs in step with the app

Every user-visible change (new feature, changed behaviour, new shortcut, notable fix) must update, in the same change
and before it's reported as done:

1. **README.md:** Features, Keyboard shortcuts, What's new and How it's built, as relevant.
2. **App version:** ask the owner whether the change is a new major version, a new minor version, or part of the
   current unreleased version, then set `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in
   `CLEARView.xcodeproj/project.pbxproj` (both configurations; the build number goes up by one per version).

Build and install the Release copy with `./install.sh`, and test that copy.
