import Foundation

extension Bundle {
    /// The app's own resources. Older SwiftPM toolchains generate a `Bundle.module` that does not look
    /// in `Contents/Resources` and traps on any Mac other than the one that built the app.
    static let appResources: Bundle = {
        if let url = Bundle.main.resourceURL?.appendingPathComponent("SimulTrans_SimulTrans.bundle"),
           let bundle = Bundle(url: url) {
            return bundle
        }
        return .module
    }()
}
