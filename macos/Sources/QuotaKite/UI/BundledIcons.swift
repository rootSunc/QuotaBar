import AppKit

extension NSImage {
    // Older SwiftPM accessors can abort before a fallback if the build tree is gone.
    #if QUOTAKITE_APP
    private static let iconBundle = Bundle.main
    #else
    private static let iconBundle = Bundle.module
    #endif

    static let quotaKiteLogo = iconBundle.image(forResource: "AppIcon")

    static func providerIcon(_ provider: Provider) -> NSImage? {
        let name = provider == .codex ? "openai" : provider.rawValue
        guard let url = iconBundle.url(forResource: name, withExtension: "png", subdirectory: "ProviderIcons") else { return nil }
        return NSImage(contentsOf: url)
    }
}
