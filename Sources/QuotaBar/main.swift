import AppKit

setvbuf(stdout, nil, _IOLBF, 0)
let arguments = CommandLine.arguments
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

if arguments.contains("--once") || arguments.contains("--png") {
    Debug.run(arguments)
} else {
    let delegate = App()
    app.delegate = delegate
    app.run()
}
