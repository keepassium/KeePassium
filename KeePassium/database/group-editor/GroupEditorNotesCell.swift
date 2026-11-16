//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact us.

import KeePassiumLib
import UIKit

protocol GroupEditorNotesCellDelegate: AnyObject {
    func didPressAboutSmartGroups(in cell: GroupEditorNotesCell)
}

final class GroupEditorNotesCell: TextViewCollectionCell {

    private var presetsButton: UIButton?
    private var infoButton: UIButton?

    weak var delegate: GroupEditorNotesCellDelegate?

    var isSmartGroup: Bool = false {
        didSet { refresh() }
    }

    override var _textFont: UIFont { .entryTextFont() }

    override func prepareForReuse() {
        super.prepareForReuse()
        isSmartGroup = false
    }

    override func _makeTitleAccessoryView() -> UIView? {
        var config = UIButton.Configuration.plain()
        config.title = LString.titlePresets
        config.contentInsets.trailing = 0
        config.buttonSize = .medium
        let button = UIButton(configuration: config)
        button.menu = makePresetsMenu()
        button.showsMenuAsPrimaryAction = true
        button.contentHorizontalAlignment = .trailing
        button.isHidden = true
        presetsButton = button
        return button
    }

    override func _makeFooterView() -> UIView? {
        var config = UIButton.Configuration.plain()
        config.title = LString.titleAboutSmartGroups
        config.contentInsets.leading = 0
        config.buttonSize = .small
        let buttonAction = UIAction { [weak self] _ in
            guard let self else { return }
            delegate?.didPressAboutSmartGroups(in: self)
        }
        let button = UIButton(configuration: config, primaryAction: buttonAction)
        button.contentHorizontalAlignment = .leading
        button.isHidden = true
        infoButton = button
        return button
    }

    private func makePresetsMenu() -> UIMenu {
        let menu = UIMenu.make(reverse: false, children: [
            makePresetMenuAction(LString.titleSmartGroupAllEntries, query: "is:entry"),
            makePresetMenuAction(LString.titleSmartGroupExpiredEntries, query: "is:entry is:expired"),
            makePresetMenuAction(LString.titleSmartGroupOTPEntries, query: "otp:*"),
            makePresetMenuAction(LString.titleSmartGroupPasskeyEntries, query: "is:passkey"),
        ])
        return menu
    }

    private func makePresetMenuAction(_ title: String, query: String) -> UIAction {
        return UIAction(title: title) { [weak self] _ in
            self?._setText(query)
        }
    }

    private func refresh() {
        presetsButton?.isHidden = !isSmartGroup
        infoButton?.isHidden = !isSmartGroup
    }
}
