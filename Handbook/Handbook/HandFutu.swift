
import Foundation
import RoodPon
import UIKit

@objcMembers
class HandFutu: NSObject {
    @MainActor @objc
    public static func loadSwView() {
        let odos = MireGameFieldView()
        odos.frame = CGRect(x: 0, y: 0, width: 200, height: 400)
    }
}
