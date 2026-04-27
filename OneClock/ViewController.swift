//
//  ViewController.swift
//  OneClock
//
//  Created by piase on 2026/4/25.
//

import UIKit

class ViewController: UIViewController {
    private let backgroundView = VanGoghTimeBackgroundView()
    private let overlayView = TimeOverlayView()
#if DEBUG
    private let debugAnimationButton = UIButton(type: .system)
    private var debugAnimationsEnabled = false
#endif

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .black
        configureBackground()
#if DEBUG
        configureDebugAnimationButton()
#endif
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        backgroundView.startAnimation()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        backgroundView.stopAnimation()
    }

    private func configureBackground() {
        backgroundView.translatesAutoresizingMaskIntoConstraints = false
        overlayView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(backgroundView)
        view.addSubview(overlayView)

        NSLayoutConstraint.activate([
            backgroundView.topAnchor.constraint(equalTo: view.topAnchor),
            backgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            backgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            backgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            overlayView.topAnchor.constraint(equalTo: view.topAnchor),
            overlayView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            overlayView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

#if DEBUG
    private func configureDebugAnimationButton() {
        var configuration = UIButton.Configuration.filled()
        configuration.title = "10x Off"
        configuration.baseBackgroundColor = UIColor.black.withAlphaComponent(0.48)
        configuration.baseForegroundColor = UIColor(red: 1.0, green: 0.88, blue: 0.58, alpha: 1)
        configuration.cornerStyle = .capsule

        debugAnimationButton.configuration = configuration
        debugAnimationButton.translatesAutoresizingMaskIntoConstraints = false
        debugAnimationButton.addTarget(self, action: #selector(toggleDebugAnimations), for: .touchUpInside)
        view.addSubview(debugAnimationButton)

        NSLayoutConstraint.activate([
            debugAnimationButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 14),
            debugAnimationButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -86),
            debugAnimationButton.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    @objc private func toggleDebugAnimations() {
        debugAnimationsEnabled.toggle()
        backgroundView.setDebugAnimationsEnabled(debugAnimationsEnabled)

        var configuration = debugAnimationButton.configuration
        configuration?.title = debugAnimationsEnabled ? "10x On" : "10x Off"
        configuration?.baseBackgroundColor = debugAnimationsEnabled
            ? UIColor(red: 0.95, green: 0.72, blue: 0.28, alpha: 0.78)
            : UIColor.black.withAlphaComponent(0.48)
        configuration?.baseForegroundColor = debugAnimationsEnabled ? .black : UIColor(red: 1.0, green: 0.88, blue: 0.58, alpha: 1)
        debugAnimationButton.configuration = configuration
    }
#endif

}
