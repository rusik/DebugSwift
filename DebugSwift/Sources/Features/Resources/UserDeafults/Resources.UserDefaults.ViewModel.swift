//
//  Resources.UserDefaults.ViewModel.swift
//  DebugSwift
//
//  Created by Matheus Gois on 15/12/23.
//  Copyright © 2023 apple. All rights reserved.
//

import Foundation

final class ResourcesUserDefaultsViewModel: NSObject, ResourcesGenericListViewModel {
    private let suiteName: String?
    private let userDefaults: UserDefaults
    private var keys = [String]()

    // MARK: - Initialization

    init(suiteName: String? = nil) {
        self.suiteName = suiteName
        self.userDefaults = suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
        super.init()
        setupKeys()
    }

    private func setupKeys() {
        keys = userDefaults.dictionaryRepresentation().keys.sorted()
        /// A suite's dictionary also holds the app's own domain and the global one,
        /// so only the keys the standard defaults don't have belong to the suite.
        if suiteName != nil {
            let standardKeys = Set(UserDefaults.standard.dictionaryRepresentation().keys)
            keys.removeAll(where: standardKeys.contains)
        }
        if let latitudeIndex = keys.firstIndex(
            of: LocationToolkit.Constants.simulatedLatitude
        ) {
            keys.remove(at: latitudeIndex)
        }
        if let longitudeIndex = keys.firstIndex(
            of: LocationToolkit.Constants.simulatedLongitude
        ) {
            keys.remove(at: longitudeIndex)
        }
    }

    // MARK: - ViewModel

    var isSearchActivated = false

    var reloadData: (() -> Void)?

    var isEditEnable: Bool { true }

    var isAddEnable: Bool { true }

    func viewTitle() -> String {
        suiteName.map { "User defaults (\($0))" } ?? "User defaults"
    }

    func numberOfItems() -> Int {
        isSearchActivated ? filteredKeys.count : keys.count
    }

    func dataSourceForItem(atIndex index: Int) -> ViewData {
        let key = isSearchActivated ? filteredKeys[index] : keys[index]
        let object = userDefaults.object(forKey: key)
        let value = (object as? Data)?.prettyPrinted() ?? "\(object ?? "")"
        return .init(title: key, value: value)
    }

    func handleClearAction() {
        for key in keys {
            userDefaults.removeObject(forKey: key)
        }
        userDefaults.synchronize()
        keys.removeAll()
        filteredKeys.removeAll()
    }

    func handleDeleteItemAction(atIndex index: Int) {
        let key = isSearchActivated ? filteredKeys.remove(at: index) : keys.remove(at: index)
        userDefaults.removeObject(forKey: key)
        userDefaults.synchronize()

        if isSearchActivated {
            keys.removeAll(where: { $0 == key })
        }
    }

    func getAddItemData() -> ResourcesGenericController.EditItemData {
        return .init(
            key: nil,
            value: nil,
            keyPlaceholder: "Enter key name",
            valuePlaceholder: "Enter value",
            title: "Add UserDefaults Item"
        )
    }

    func getEditItemData(atIndex index: Int) -> ResourcesGenericController.EditItemData {
        let key = isSearchActivated ? filteredKeys[index] : keys[index]
        let value = userDefaults.object(forKey: key)
        let stringValue = String(describing: value ?? "")
        
        return .init(
            key: key,
            value: stringValue,
            keyPlaceholder: "Enter key name",
            valuePlaceholder: "Enter value",
            title: "Edit UserDefaults Item"
        )
    }

    func updateItem(atIndex index: Int, key: String, value: String) {
        // Keys can't be changed in UserDefaults, so we just update the value
        let currentKey = isSearchActivated ? filteredKeys[index] : keys[index]
        saveValue(value, forKey: currentKey)
        setupKeys()
    }

    func addItem(key: String, value: String) {
        saveValue(value, forKey: key)
        setupKeys()
    }

    private func saveValue(_ value: String, forKey key: String) {
        // Try to parse the value to appropriate type
        if let intValue = Int(value) {
            userDefaults.set(intValue, forKey: key)
        } else if let doubleValue = Double(value) {
            userDefaults.set(doubleValue, forKey: key)
        } else if let boolValue = Bool(value) {
            userDefaults.set(boolValue, forKey: key)
        } else if let data = value.data(using: .utf8),
                  let jsonObject = try? JSONSerialization.jsonObject(with: data) {
            userDefaults.set(jsonObject, forKey: key)
        } else {
            userDefaults.set(value, forKey: key)
        }
        
        userDefaults.synchronize()
    }

    func emptyListDescriptionString() -> String {
        "No data found in the " + (suiteName.map { "User Defaults (\($0))" } ?? "User Defaults")
    }

    func exportData() -> Data {
        var exportDict = [String: Any]()
        
        for key in keys {
            if let value = userDefaults.object(forKey: key) {
                exportDict[key] = convertToJSONCompatible(value)
            }
        }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: exportDict, options: .prettyPrinted)
            return jsonData
        } catch {
            print("Export error: \(error)")
            return Data()
        }
    }
    
    private func convertToJSONCompatible(_ value: Any) -> Any {
        if let data = value as? Data {
            return data.base64EncodedString()
        } else if let dict = value as? [String: Any] {
            return sanitizeForJSON(dict)
        } else if let array = value as? [Any] {
            return array.map { convertToJSONCompatible($0) }
        } else {
            return value
        }
    }
    
    private func sanitizeForJSON(_ dict: [String: Any]) -> [String: Any] {
        var sanitized = [String: Any]()
        for (key, value) in dict {
            sanitized[key] = convertToJSONCompatible(value)
        }
        return sanitized
    }

    // MARK: - Search Functionality

    private var filteredKeys = [String]()

    func filterContentForSearchText(_ searchText: String) {
        if searchText.isEmpty {
            filteredKeys = keys
        } else {
            filteredKeys = keys.filter { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    func keyExists(_ key: String) -> Bool {
        return keys.contains(key)
    }
}
