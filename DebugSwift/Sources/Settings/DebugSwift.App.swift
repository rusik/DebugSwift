//
//  DebugSwift.App.swift
//  DebugSwift
//
//  Created by Matheus Gois on 11/06/24.
//

import UIKit

extension DebugSwift {
    public class App: @unchecked Sendable {
        public static let shared = App()
        private init() {}
        
        public var customInfo: (() -> [CustomData])?
        public var customAction: (() -> [CustomAction])?
        public var customControllers: (() -> [UIViewController])?

        /// Suites the Resources tab lists next to `UserDefaults.standard`, e.g. an app group.
        public var userDefaultsSuiteNames: [String] = []

        /// The style the debugger is drawn in. `.unspecified` follows the app's own style.
        /// Set it before `setup()`: screens read it when they are created.
        public var interfaceStyle: UIUserInterfaceStyle = .dark

        @MainActor private var _defaultControllers: [UIViewController & MainFeatureType]?
        
        @MainActor var defaultControllers: [UIViewController & MainFeatureType] {
            get {
                if _defaultControllers == nil {
                    _defaultControllers = [
                        NetworkViewController(),
                        PerformanceViewController(),
                        InterfaceViewController(),
                        ResourcesViewController(),
                        AppViewController()
                    ]
                }
                return _defaultControllers!
            }
            set {
                _defaultControllers = newValue
            }
        }

        var disableMethods: [DebugSwiftSwizzleFeature] = []
        
        @MainActor
        @discardableResult
        public static func presentDebugger() -> App.Type {
            WindowManager.presentDebugger()
            return self
        }

        @MainActor
        @discardableResult
        public static func removeDebugger() -> App.Type {
            WindowManager.removeDebugger()
            return self
        }
    }
}
