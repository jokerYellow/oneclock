//
//  TimeOverlayView.swift
//  OneClock
//
//  Created by Codex on 2026/4/25.
//

import UIKit

final class TimeOverlayView: UIView {
    private let titleLabel = UILabel()
    private let timeLabel = UILabel()
    private let dateLabel = UILabel()
    private let cardView = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let cardLabel = UILabel()
    private let clockFormatter = DateFormatter()
    private let dateFormatter = DateFormatter()
    private var timer: Timer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureFormatters()
        configureViews()
        updateTime()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()

        if window == nil {
            timer?.invalidate()
            timer = nil
        } else if timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                self?.updateTime()
            }
        }
    }

    private func configureFormatters() {
        clockFormatter.locale = Locale.autoupdatingCurrent
        clockFormatter.dateFormat = DateFormatter.dateFormat(fromTemplate: "HHmm", options: 0, locale: .autoupdatingCurrent)

        dateFormatter.locale = Locale.autoupdatingCurrent
        dateFormatter.dateFormat = DateFormatter.dateFormat(fromTemplate: "EEEE MMM d", options: 0, locale: .autoupdatingCurrent)
    }

    private func configureViews() {
        isUserInteractionEnabled = false

        titleLabel.text = "ONE CLOCK"
        titleLabel.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = UIColor(white: 1, alpha: 0.72)
        titleLabel.textAlignment = .center
        titleLabel.letterSpacing = 1.8

        timeLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 82, weight: .thin)
        timeLabel.textColor = UIColor(red: 1.0, green: 0.89, blue: 0.62, alpha: 1)
        timeLabel.textAlignment = .center
        timeLabel.adjustsFontSizeToFitWidth = true
        timeLabel.minimumScaleFactor = 0.55
        timeLabel.layer.shadowColor = UIColor(red: 0.0, green: 0.02, blue: 0.08, alpha: 1).cgColor
        timeLabel.layer.shadowOpacity = 0.85
        timeLabel.layer.shadowRadius = 18
        timeLabel.layer.shadowOffset = CGSize(width: 0, height: 7)

        dateLabel.font = UIFont.systemFont(ofSize: 17, weight: .medium)
        dateLabel.textColor = UIColor(white: 1, alpha: 0.82)
        dateLabel.textAlignment = .center

        cardView.layer.cornerRadius = 8
        cardView.layer.cornerCurve = .continuous
        cardView.clipsToBounds = true
        cardView.layer.borderColor = UIColor(red: 1.0, green: 0.78, blue: 0.38, alpha: 0.24).cgColor
        cardView.layer.borderWidth = 1

        cardLabel.text = "Quiet light, moving slowly."
        cardLabel.font = UIFont.systemFont(ofSize: 15, weight: .regular)
        cardLabel.textColor = UIColor(white: 1, alpha: 0.78)
        cardLabel.textAlignment = .center
        cardLabel.numberOfLines = 2

        [titleLabel, timeLabel, dateLabel, cardView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            addSubview($0)
        }

        cardLabel.translatesAutoresizingMaskIntoConstraints = false
        cardView.contentView.addSubview(cardLabel)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 18),
            titleLabel.centerXAnchor.constraint(equalTo: centerXAnchor),

            timeLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 26),
            timeLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -26),
            timeLabel.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -52),

            dateLabel.topAnchor.constraint(equalTo: timeLabel.bottomAnchor, constant: 10),
            dateLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 30),
            dateLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -30),

            cardView.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 28),
            cardView.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -28),
            cardView.centerXAnchor.constraint(equalTo: centerXAnchor),
            cardView.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -30),
            cardView.widthAnchor.constraint(lessThanOrEqualToConstant: 310),

            cardLabel.topAnchor.constraint(equalTo: cardView.contentView.topAnchor, constant: 13),
            cardLabel.bottomAnchor.constraint(equalTo: cardView.contentView.bottomAnchor, constant: -13),
            cardLabel.leadingAnchor.constraint(equalTo: cardView.contentView.leadingAnchor, constant: 18),
            cardLabel.trailingAnchor.constraint(equalTo: cardView.contentView.trailingAnchor, constant: -18)
        ])
    }

    private func updateTime() {
        let now = Date()
        timeLabel.text = clockFormatter.string(from: now)
        dateLabel.text = dateFormatter.string(from: now)
    }
}

private extension UILabel {
    var letterSpacing: CGFloat {
        get { 0 }
        set {
            guard let text else { return }
            attributedText = NSAttributedString(
                string: text,
                attributes: [.kern: newValue]
            )
        }
    }
}
