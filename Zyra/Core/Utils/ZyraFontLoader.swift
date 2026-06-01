import CoreText
import UIKit

enum ZyraFontLoader {
    static let writingGhostFileName = "LXGWWenKai-Bold"
    static let writingGhostPostScriptName = "LXGWWenKai-Bold"

    private static var didRegister = false

    static func registerBundledFontsIfNeeded() {
        guard !didRegister else { return }
        didRegister = true

        guard let url = Bundle.main.url(forResource: writingGhostFileName, withExtension: "ttf") else {
            return
        }

        var error: Unmanaged<CFError>?
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
    }

    static func writingGhostUIFont(size: CGFloat) -> UIFont {
        registerBundledFontsIfNeeded()

        if let font = UIFont(name: writingGhostPostScriptName, size: size) {
            return font
        }

        if let url = Bundle.main.url(forResource: writingGhostFileName, withExtension: "ttf"),
           let dataProvider = CGDataProvider(url: url as CFURL),
           let cgFont = CGFont(dataProvider) {
            let ctFont = CTFontCreateWithGraphicsFont(cgFont, size, nil, nil)
            return ctFont as UIFont
        }

        return UIFont.systemFont(ofSize: size, weight: .bold)
    }
}
