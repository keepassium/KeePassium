//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
// 
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import UIKit

class PlaceholderVC: UIViewController {

    static func make() -> UIViewController {
        return PlaceholderVC()
    }

    override var isPlaceholder: Bool {
        return true
    }

    override func loadView() {
        let rootView = UIView()
        rootView.backgroundColor = .systemGroupedBackground

        let imageView = UIImageView(image: UIImage(asset: .placeholderLogo))
        imageView.alpha = 0.8
        imageView.contentMode = .center
        imageView.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(imageView)

        NSLayoutConstraint.activate([
            imageView.centerXAnchor.constraint(equalTo: rootView.safeAreaLayoutGuide.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: rootView.centerYAnchor)
        ])

        view = rootView
    }
}

extension UIViewController {

    @objc public var isPlaceholder: Bool {
        return false
    }
}
