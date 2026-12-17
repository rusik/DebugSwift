//
//  Performance.FPSCalculator.swift
//  DebugSwift
//
//  Created by Matheus Gois on 15/12/23.
//  Copyright © 2023 apple. All rights reserved.
//

import QuartzCore
import UIKit

public class FPSCounter: NSObject {
    class DisplayLinkProxy: NSObject {
        @objc weak var parentCounter: FPSCounter?
        @objc func updateFromDisplayLink(_ displayLink: CADisplayLink) {
            parentCounter?.updateFromDisplayLink(displayLink)
        }
    }

    private let displayLink: CADisplayLink
    private let displayLinkProxy: DisplayLinkProxy

    override public init() {
        self.displayLinkProxy = DisplayLinkProxy()
        self.displayLink = CADisplayLink(
            target: displayLinkProxy,
            selector: #selector(DisplayLinkProxy.updateFromDisplayLink(_:))
        )

        super.init()

        displayLinkProxy.parentCounter = self
    }

    deinit {
        self.displayLink.invalidate()
    }

    /// Delay between FPS updates. Longer delays mean more averaged FPS numbers.
    @objc public var notificationDelay: TimeInterval = 1.0

    var fps: CGFloat = .zero

    // MARK: - Tracking

    private var runloop: RunLoop?
    private var mode: RunLoop.Mode?

    var isTracking: Bool {
        runloop != nil
    }

    @MainActor
    @objc public func startTracking(inRunLoop runloop: RunLoop = .main, mode: RunLoop.Mode = .common) {
        stopTracking()

        displayLink.requestMaximumFrameRate()
        self.runloop = runloop
        self.mode = mode
        displayLink.add(to: runloop, forMode: mode)
    }

    @objc public func stopTracking() {
        guard let runloop, let mode else { return }

        displayLink.remove(from: runloop, forMode: mode)
        self.runloop = nil
        self.mode = nil
        lastTimestamp = nil
        numberOfFrames = 0
        fps = .zero
    }

    // MARK: - Handling Frame Updates

    private var lastTimestamp: CFTimeInterval?
    private var numberOfFrames = 0

    private func updateFromDisplayLink(_ displayLink: CADisplayLink) {
        guard let lastTimestamp else {
            lastTimestamp = displayLink.timestamp
            return
        }

        numberOfFrames += 1

        let elapsedTime = displayLink.timestamp - lastTimestamp

        if elapsedTime >= notificationDelay {
            fps = CGFloat(round(Double(numberOfFrames) / elapsedTime))
            self.lastTimestamp = displayLink.timestamp
            numberOfFrames = 0
        }
    }
}

extension UIScreen {
    /// The highest refresh rate the main screen supports, e.g. 120 on ProMotion displays.
    @MainActor
    static var maximumFPS: Double {
        Double(main.maximumFramesPerSecond)
    }
}

extension CADisplayLink {
    /// Without a preferred range the system picks a display link's rate itself and can keep it
    /// below the screen's maximum on a ProMotion display, so an FPS counter would show 60 FPS
    /// in an app that renders at 120.
    @MainActor
    func requestMaximumFrameRate() {
        let maximum = UIScreen.maximumFPS
        if #available(iOS 15.0, *) {
            preferredFrameRateRange = CAFrameRateRange(
                minimum: Float(maximum),
                maximum: Float(maximum),
                preferred: Float(maximum)
            )
        } else {
            preferredFramesPerSecond = Int(maximum)
        }
    }
}
