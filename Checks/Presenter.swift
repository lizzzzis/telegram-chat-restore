import UIKit
import SwiftUI

@available(iOS 17, *)
@MainActor func makeChatRestoreController(dark: Bool, cancel: String) -> UIViewController {
    let host = UIHostingController(rootView: CRRoot(cancelLabel:cancel))
    host.overrideUserInterfaceStyle = dark ? .dark : .light
    host.modalPresentationStyle = .pageSheet
    return host
}
