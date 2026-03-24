import SwiftUI
import UIKit

enum AppResources {
    static let bundle: Bundle = {
        resolveBundle(named: "BeastLocator_BeastLocator") ?? .main
    }()

    static func image(named name: String) -> UIImage? {
        UIImage(named: name, in: bundle, compatibleWith: nil)
            ?? loadImage(named: name, bundle: bundle)
            ?? UIImage(named: name, in: .main, compatibleWith: nil)
            ?? loadImage(named: name, bundle: .main)
    }

    static func url(forResource name: String, withExtension fileExtension: String) -> URL? {
        bundle.url(forResource: name, withExtension: fileExtension)
            ?? Bundle.main.url(forResource: name, withExtension: fileExtension)
    }

    private static func loadImage(named name: String, bundle: Bundle) -> UIImage? {
        for fileExtension in ["png", "jpg", "jpeg"] {
            if let path = bundle.path(forResource: name, ofType: fileExtension),
               let image = UIImage(contentsOfFile: path) {
                return image
            }
        }
        return nil
    }

    private static func resolveBundle(named name: String) -> Bundle? {
        let directURLs = rootBundles.flatMap { root in
            [
                root.resourceURL?.appendingPathComponent("\(name).bundle"),
                root.bundleURL.appendingPathComponent("\(name).bundle"),
                root.builtInPlugInsURL?.appendingPathComponent("\(name).bundle"),
                root.privateFrameworksURL?.appendingPathComponent("\(name).bundle"),
            ]
        }

        for url in directURLs.compactMap({ $0 }) {
            if let bundle = Bundle(url: url) {
                return bundle
            }
        }

        for root in rootBundles {
            if let enumerator = FileManager.default.enumerator(
                at: root.bundleURL,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) {
                for case let url as URL in enumerator {
                    guard url.lastPathComponent == "\(name).bundle" else { continue }
                    if let bundle = Bundle(url: url) {
                        return bundle
                    }
                }
            }
        }

        return nil
    }

    private static var rootBundles: [Bundle] {
        var seen = Set<URL>()
        var bundles: [Bundle] = []
        for bundle in [Bundle(for: BundleProbe.self), Bundle.main] {
            let url = bundle.bundleURL.standardizedFileURL.resolvingSymlinksInPath()
            if seen.insert(url).inserted {
                bundles.append(bundle)
            }
        }
        return bundles
    }
}

private final class BundleProbe {}

struct AppResourceImage: View {
    let name: String

    var body: some View {
        Group {
            if let image = AppResources.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .renderingMode(.original)
            } else {
                Color.clear
            }
        }
    }
}
