import Foundation

let watcher = NSHomeDirectory() + "/.local/bin/theme-appearance-watch"
let appearanceKey = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppleInterfaceStyle"

func runWatcher() {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/bin/bash")
    p.arguments = [watcher]
    try? p.run()
}

final class AppearanceObserver: NSObject {
    override func observeValue(
        forKeyPath keyPath: String?, of object: Any?,
        change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?
    ) {
        runWatcher()
    }
}

let appearanceObserver = AppearanceObserver()
UserDefaults.standard.addObserver(appearanceObserver, forKeyPath: appearanceKey, options: [], context: nil)

DistributedNotificationCenter.default().addObserver(
    forName: NSNotification.Name("com.apple.screenIsUnlocked"),
    object: nil, queue: nil
) { _ in runWatcher() }

runWatcher()

RunLoop.main.run()
