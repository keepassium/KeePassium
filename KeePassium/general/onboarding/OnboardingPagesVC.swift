//  KeePassium Password Manager
//  Copyright © 2018-2025 KeePassium Labs <info@keepassium.com>
//
//  This program is free software: you can redistribute it and/or modify it
//  under the terms of the GNU General Public License version 3 as published
//  by the Free Software Foundation: https://www.gnu.org/licenses/).
//  For commercial licensing, please contact the author.

import Foundation
import UIKit

final class OnboardingPagesVC: UIPageViewController {

    private lazy var pages: [UIViewController] = steps.map {
        OnboardingStepVC(step: $0)
    }

    private var currentIndex: Int? {
        viewControllers?.first.flatMap { pages.firstIndex(of: $0) }
    }

    private let steps: [OnboardingStep]

    public var currentStep: OnboardingStep? {
        guard let currentIndex else {
            return nil
        }
        return steps[currentIndex]
    }

    public var canSkipRemainingSteps: Bool {
        let remainingSteps = steps.suffix(from: currentIndex ?? 0)
        return remainingSteps.allSatisfy { $0.canSkip }
    }

    public var onStateUpdate: ((OnboardingPagesVC) -> Void)?

    private lazy var pageControl: UIPageControl = {
        let pageControl = UIPageControl()
        pageControl.numberOfPages = steps.count
        pageControl.backgroundStyle = .minimal
        pageControl.currentPageIndicatorTintColor = .actionTint
        pageControl.pageIndicatorTintColor = .secondaryLabel
        pageControl.isAccessibilityElement = false
        pageControl.isUserInteractionEnabled = false
        return pageControl
    }()

    private lazy var closeButton = UIBarButtonItem(
        systemItem: .close,
        primaryAction: UIAction { [weak self] _ in
            self?.dismiss(animated: true)
        }
    )

    init(steps: [OnboardingStep]) {
        self.steps = steps
        super.init(transitionStyle: .scroll, navigationOrientation: .horizontal)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = ImageAsset.backgroundPattern.asColor()

        let appearance = UINavigationBarAppearance()
        appearance.configureWithTransparentBackground()
        navigationItem.standardAppearance = appearance
        navigationItem.titleView = pageControl
        navigationItem.leftBarButtonItem = closeButton

        dataSource = self
        delegate = self

        if let firstVC = pages.first {
            setViewControllers([firstVC], direction: .forward, animated: false, completion: nil)
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        updateControls()
    }

    private func updateControls() {
        let index = currentIndex ?? 0
        pageControl.currentPage = index
        closeButton.isHidden = !canSkipRemainingSteps
        onStateUpdate?(self)
    }
}

extension OnboardingPagesVC: UIPageViewControllerDelegate {
    func pageViewController(
        _ pageViewController: UIPageViewController,
        didFinishAnimating finished: Bool,
        previousViewControllers: [UIViewController],
        transitionCompleted completed: Bool
    ) {
        updateControls()
    }
}

extension OnboardingPagesVC: UIPageViewControllerDataSource {
    func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerBefore viewController: UIViewController
    ) -> UIViewController? {
        guard let currentIndex = pages.firstIndex(of: viewController) else {
            return nil
        }

        let previousIndex = currentIndex - 1
        guard previousIndex >= 0 else {
            return nil
        }

        return pages[previousIndex]
    }

    func pageViewController(
        _ pageViewController: UIPageViewController,
        viewControllerAfter viewController: UIViewController
    ) -> UIViewController?
    {
        guard let currentIndex = pages.firstIndex(of: viewController),
              steps[currentIndex].canSkip
        else {
            return nil
        }

        let nextIndex = currentIndex + 1
        guard nextIndex < pages.count else {
            return nil
        }
        return pages[nextIndex]
    }

    @discardableResult
    func showNext() -> Bool {
        guard let currentIndex,
              currentIndex + 1 < pages.count
        else {
            return false
        }

        setViewControllers([pages[currentIndex + 1]], direction: .forward, animated: true) { [weak self] _ in
            self?.updateControls()
        }
        return true
    }
}
