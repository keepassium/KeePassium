//  KeePassium Password Manager
//  Copyright © 2018-2026 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import KeePassiumLib
import UIKit

final class S3ConnectionSetupVC: BaseListViewController<S3ConnectionSetupVC.Section, S3ConnectionSetupVC.Item> {
    protocol Delegate: AnyObject {
        func didPressDone(
            profile: S3ConnectionProfile,
            credential: NetworkCredential,
            in viewController: S3ConnectionSetupVC
        )
    }

    enum Section: Hashable, ListSection {
        case endpoint
        case file
        case credentials
        case advanced

        var header: String? {
            switch self {
            case .endpoint: return LString.sectionS3Endpoint
            case .file: return LString.sectionS3File
            case .credentials: return LString.sectionS3Credentials
            case .advanced: return LString.sectionS3Advanced
            }
        }

        var footer: String? { nil }
    }

    enum Item: Hashable, ListItemProtocol {
        case textField(TextFieldCollectionCell.Config)
        case protectedTextField(TextFieldCollectionCell.Config)
        case picker(PickerCell.Config)
        case toggle(ToggleCell.Config)

        var canBeHighlighted: Bool {
            switch self {
            case .textField, .protectedTextField, .toggle:
                return false
            case .picker:
                return true
            }
        }

        var primaryAction: (() -> Void)? { nil }
    }

    private enum FieldID {
        static let endpoint = "endpoint"
        static let region = "region"
        static let bucket = "bucket"
        static let browsePrefix = "browsePrefix"
        static let objectKey = "objectKey"
        static let accessKeyID = "accessKeyID"
        static let secretAccessKey = "secretAccessKey"
        static let sessionToken = "sessionToken"
    }

    private static let endpointURLPlaceholder = "https://s3.example.com"

    weak var delegate: Delegate?
    private(set) var profile: S3ConnectionProfile
    private var isBusy = false

    private lazy var titleView: SpinnerLabel = {
        let view = SpinnerLabel(frame: .zero)
        view.label.text = profile.title
        view.label.font = .preferredFont(forTextStyle: .headline)
        view.spinner.startAnimating()
        return view
    }()

    private var doneButton: UIBarButtonItem!
    private var _textFieldCellRegistration: UICollectionView
        .CellRegistration<TextFieldCollectionCell, TextFieldCollectionCell.Config>!
    private var _protectedTextFieldCellRegistration: UICollectionView
        .CellRegistration<ProtectedTextFieldCollectionCell, TextFieldCollectionCell.Config>!

    init(profile: S3ConnectionProfile) {
        self.profile = profile
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("Not implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.titleView = titleView
        setupDoneButton()
    }

    private func setupDoneButton() {
        doneButton = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in
            self?.didPressDone()
        })
        navigationItem.rightBarButtonItem = doneButton
    }

    override func _setupDataSource() {
        _textFieldCellRegistration = TextFieldCollectionCell.makeRegistration()
        _protectedTextFieldCellRegistration = ProtectedTextFieldCollectionCell.makeRegistration()
        super._setupDataSource()
    }

    override func _dequeueCell(
        for item: Item,
        at indexPath: IndexPath,
        in collectionView: UICollectionView
    ) -> UICollectionViewCell? {
        switch item {
        case .textField(let cfg):
            return collectionView.dequeueConfiguredReusableCell(
                using: _textFieldCellRegistration,
                for: indexPath,
                item: cfg
            )
        case .protectedTextField(let cfg):
            return collectionView.dequeueConfiguredReusableCell(
                using: _protectedTextFieldCellRegistration,
                for: indexPath,
                item: cfg
            )
        case .picker(let cfg):
            return collectionView.dequeueConfiguredReusableCell(
                using: _pickerCellRegistration,
                for: indexPath,
                item: cfg
            )
        case .toggle(let cfg):
            return collectionView.dequeueConfiguredReusableCell(
                using: _toggleCellRegistration,
                for: indexPath,
                item: cfg
            )
        }
    }

    override func _makeSectionFooterRegistration()
        -> UICollectionView.SupplementaryRegistration<UICollectionViewListCell>
    {
        return UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionFooter
        ) { [weak self] view, _, indexPath in
            guard let self else { return }
            let section = self._dataSource.sectionIdentifier(for: indexPath.section)
            var content = view.defaultContentConfiguration()
            content.text = self._footerText(for: section)
            view.contentConfiguration = content
        }
    }

    override func refresh() {
        titleView.label.text = profile.title
        var snapshot = NSDiffableDataSourceSnapshot<Section, Item>()
        let sections = currentSections
        snapshot.appendSections(sections)
        for section in sections {
            snapshot.appendItems(items(for: section), toSection: section)
        }
        _dataSource.apply(snapshot, animatingDifferences: false)
        refreshEndpointFooter()
        refreshDoneButton()
    }

    private func refreshDoneButton() {
        guard isViewLoaded else { return }
        doneButton.isEnabled = profile.isValid && !isBusy
    }

    private var currentSections: [Section] {
        var sections: [Section] = [.endpoint, .file, .credentials]
        if profile.provider.allowsUntrustedCertificate {
            sections.append(.advanced)
        }
        return sections
    }

    private func items(for section: Section) -> [Item] {
        switch section {
        case .endpoint: return endpointItems()
        case .file: return fileItems()
        case .credentials: return credentialsItems()
        case .advanced: return advancedItems()
        }
    }

    private func endpointItems() -> [Item] {
        var items: [Item] = []
        if profile.provider.endpointField == .editable {
            items.append(makeEndpointFieldItem())
        }
        if profile.provider.regionField != .hidden {
            items.append(makeRegionItem())
        }
        items.append(makeAddressingItem())
        items.append(makeBucketItem())
        return items
    }

    private func fileItems() -> [Item] {
        var items: [Item] = [makeModeItem()]
        switch profile.accessMode {
        case .browse:
            items.append(makeBrowsePrefixItem())
        case .direct:
            items.append(makeObjectKeyItem())
        }
        return items
    }

    private func credentialsItems() -> [Item] {
        [
            makeAccessKeyIDItem(),
            makeSecretAccessKeyItem(),
            makeSessionTokenItem(),
        ]
    }

    private func advancedItems() -> [Item] {
        [makeAllowUntrustedItem()]
    }

    private func makeEndpointFieldItem() -> Item {
        .textField(makeTextFieldConfig(
            inputID: FieldID.endpoint,
            text: profile.endpointText,
            placeholder: Self.endpointURLPlaceholder,
            accessibilityLabel: LString.titleS3EndpointURL,
            keyboardType: .URL,
            onChange: { [weak self] text in
                self?.profile.endpointText = text
                self?.refreshEndpointFooter()
            }
        ))
    }

    private func makeRegionItem() -> Item {
        if profile.provider.regions.isEmpty {
            return .textField(makeTextFieldConfig(
                inputID: FieldID.region,
                text: profile.region,
                placeholder: LString.titleS3Region,
                keyboardType: .asciiCapable,
                onChange: { [weak self] text in
                    self?.profile.region = text
                }
            ))
        }
        return .picker(PickerCell.Config(
            title: LString.titleS3Region,
            isEnabled: !isBusy,
            value: profile.region,
            menu: makeRegionMenu()
        ))
    }

    private func makeAddressingItem() -> Item {
        .picker(PickerCell.Config(
            title: LString.titleS3Addressing,
            isEnabled: !isBusy,
            value: profile.addressingStyle.title,
            menu: makeAddressingMenu()
        ))
    }

    private func makeBucketItem() -> Item {
        .textField(makeTextFieldConfig(
            inputID: FieldID.bucket,
            text: profile.bucket,
            placeholder: LString.titleS3Bucket,
            onChange: { [weak self] text in
                guard let self else { return }
                self.profile.bucket = text
                self.refreshEndpointFooter()
            }
        ))
    }

    private func makeModeItem() -> Item {
        .picker(PickerCell.Config(
            title: LString.titleS3AccessMode,
            isEnabled: !isBusy,
            value: profile.accessMode.title,
            menu: makeModeMenu()
        ))
    }

    private func makeBrowsePrefixItem() -> Item {
        .textField(makeTextFieldConfig(
            inputID: FieldID.browsePrefix,
            text: profile.browsePrefix,
            placeholder: LString.s3BrowseModePlaceholder,
            keyboardType: .URL,
            onChange: { [weak self] text in
                self?.profile.browsePrefix = text
            }
        ))
    }

    private func makeObjectKeyItem() -> Item {
        .textField(makeTextFieldConfig(
            inputID: FieldID.objectKey,
            text: profile.objectKey,
            placeholder: LString.s3DirectModePlaceholder,
            keyboardType: .URL,
            onChange: { [weak self] text in
                self?.profile.objectKey = text
            }
        ))
    }

    private func makeAccessKeyIDItem() -> Item {
        .textField(makeTextFieldConfig(
            inputID: FieldID.accessKeyID,
            text: profile.accessKeyID,
            placeholder: LString.titleS3AccessKeyID,
            keyboardType: .asciiCapable,
            onChange: { [weak self] text in
                self?.profile.accessKeyID = text
            }
        ))
    }

    private func makeSecretAccessKeyItem() -> Item {
        .protectedTextField(makeTextFieldConfig(
            inputID: FieldID.secretAccessKey,
            text: profile.secretAccessKey,
            placeholder: LString.titleS3SecretAccessKey,
            keyboardType: .asciiCapable,
            onChange: { [weak self] text in
                self?.profile.secretAccessKey = text
            }
        ))
    }

    private func makeSessionTokenItem() -> Item {
        .protectedTextField(makeTextFieldConfig(
            inputID: FieldID.sessionToken,
            text: profile.sessionToken,
            placeholder: LString.titleS3SessionToken,
            keyboardType: .asciiCapable,
            onChange: { [weak self] text in
                self?.profile.sessionToken = text
            }
        ))
    }

    private func makeAllowUntrustedItem() -> Item {
        .toggle(ToggleCell.Config(
            title: LString.titleAllowUntrustedCertificate,
            isEnabled: !isBusy,
            isOn: profile.allowUntrusted,
            handler: { [weak self] cfg in
                self?.profile.allowUntrusted = cfg.isOn
                self?.refreshDoneButton()
            }
        ))
    }

    private func makeTextFieldConfig(
        inputID: String,
        text: String,
        placeholder: String,
        accessibilityLabel: String? = nil,
        keyboardType: UIKeyboardType = .default,
        onChange: @escaping (String) -> Void
    ) -> TextFieldCollectionCell.Config {
        let next = nextInputID(after: inputID)
        return TextFieldCollectionCell.Config(
            title: "",
            text: text,
            placeholder: placeholder,
            accessibilityLabel: accessibilityLabel,
            isEnabled: !isBusy,
            inputID: inputID,
            nextInputID: next,
            keyboardType: keyboardType,
            returnKeyType: next == nil ? .continue : .next,
            textDidChange: { [weak self] text in
                onChange(text)
                self?.refreshDoneButton()
            },
            didPressReturn: { [weak self] targetID in
                guard let self else { return }
                if let targetID {
                    self.focusField(id: targetID)
                } else {
                    self.view.endEditing(true)
                    self.didPressDone()
                }
            }
        )
    }

    private var textFieldChain: [String] {
        var ids: [String] = []
        if profile.provider.endpointField == .editable {
            ids.append(FieldID.endpoint)
        }
        if profile.provider.regionField != .hidden && profile.provider.regions.isEmpty {
            ids.append(FieldID.region)
        }
        ids.append(FieldID.bucket)
        switch profile.accessMode {
        case .browse:
            ids.append(FieldID.browsePrefix)
        case .direct:
            ids.append(FieldID.objectKey)
        }
        ids.append(contentsOf: [FieldID.accessKeyID, FieldID.secretAccessKey, FieldID.sessionToken])
        return ids
    }

    private func nextInputID(after inputID: String) -> String? {
        let chain = textFieldChain
        guard let index = chain.firstIndex(of: inputID),
              index + 1 < chain.count
        else { return nil }
        return chain[index + 1]
    }

    private func focusField(id: String) {
        for cell in _collectionView.visibleCells {
            if let textFieldCell = cell as? TextFieldCollectionCell,
                textFieldCell.inputID == id
            {
                textFieldCell.focusTextField()
            }
        }
    }

    internal func _footerText(for section: Section?) -> String? {
        switch section {
        case .endpoint:
            if let issue = profile.validationIssue {
                Diag.debug("S3 setup invalid: \(issue.debugDescription)")
                return issue.description
            }
            let preview = profile.endpointPreview
            return preview
        case .file:
            switch profile.accessMode {
            case .browse:
                return LString.s3BrowseModeDescription
            case .direct:
                return nil
            }
        case .credentials, .advanced, .none:
            return nil
        }
    }

    private func refreshEndpointFooter() {
        guard isViewLoaded else { return }
        guard let sectionIndex = _dataSource.snapshot().indexOfSection(.endpoint),
              let footer = _collectionView.supplementaryView(
                  forElementKind: UICollectionView.elementKindSectionFooter,
                  at: IndexPath(item: 0, section: sectionIndex)
              ) as? UICollectionViewListCell
        else { return }

        var content = footer.defaultContentConfiguration()
        content.text = _footerText(for: .endpoint)
        footer.contentConfiguration = content
    }

    private func makeRegionMenu() -> UIMenu {
        let regions = profile.provider.regions
        if regions.isEmpty {
            assertionFailure("Regions are empty, better hide the cell")
            return UIMenu(children: [])
        }

        let groups = Dictionary(grouping: regions, by: { $0.code.prefix(2).localizedUppercase })
        let menus = groups.keys
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            .compactMap { prefix -> UIMenu? in
                guard let regionsInGroup = groups[prefix] else { return nil }
                let sorted = regionsInGroup.sorted {
                    $0.code.localizedStandardCompare($1.code) == .orderedAscending
                }
                let actions = sorted.map { region in
                    UIAction(
                        title: region.code,
                        state: region.code == profile.region ? .on : .off
                    ) { [weak self] _ in
                        self?.didSelectRegion(region.code)
                    }
                }
                return UIMenu(title: prefix, children: actions)
            }
        return UIMenu(children: menus)
    }

    private func makeAddressingMenu() -> UIMenu {
        let actions = S3AddressingStyle.allCases.map { style in
            UIAction(
                title: style.title,
                state: style == profile.addressingStyle ? .on : .off
            ) { [weak self] _ in
                self?.profile.addressingStyle = style
                self?.refresh()
            }
        }
        return UIMenu(children: actions)
    }

    private func makeModeMenu() -> UIMenu {
        let actions = S3AccessMode.allCases.map { accessMode in
            UIAction(
                title: accessMode.title,
                state: accessMode == profile.accessMode ? .on : .off
            ) { [weak self] _ in
                self?.profile.accessMode = accessMode
                self?.refresh()
            }
        }
        return UIMenu(children: actions)
    }

    private func didSelectRegion(_ region: String) {
        profile.region = region
        if let endpoint = profile.provider.defaultEndpointString(region: region) {
            profile.endpointText = endpoint
        }
        refresh()
    }

    private func didPressDone() {
        guard doneButton.isEnabled,
              let credential = NetworkCredential(profile)
        else { return }
        delegate?.didPressDone(profile: profile, credential: credential, in: self)
    }
}

extension S3ConnectionSetupVC: BusyStateIndicating {
    func indicateState(isBusy: Bool) {
        titleView.showSpinner(isBusy, animated: true)
        self.isBusy = isBusy
        _collectionView.isUserInteractionEnabled = !isBusy
        refreshDoneButton()
    }
}

private extension S3AddressingStyle {
    var title: String {
        switch self {
        case .virtualHosted: return LString.titleS3AddressingVirtualHosted
        case .pathStyle: return LString.titleS3AddressingPathStyle
        }
    }
}

private extension S3AccessMode {
    var title: String {
        switch self {
        case .browse: return LString.titleS3AccessModeBrowse
        case .direct: return LString.titleS3AccessModeDirect
        }
    }
}
