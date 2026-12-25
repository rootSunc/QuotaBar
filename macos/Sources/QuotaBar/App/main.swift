import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = CommandLine.arguments
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

if arguments.contains("--once") || arguments.contains("--tokens") || arguments.contains("--png") {
    Debug.run(arguments)
} else {
    let delegate = AppDelegate()
    app.delegate = delegate
    app.run()
}
