//
//  LocalizationHelper.swift
//  LanRead
//
//  Created by AI Assistant on 2025/1/20.
//

import Foundation

/// Helper class for dynamic localization based on app settings
class LocalizationHelper {
    
    /// Get localized string based on current app language setting
    /// - Parameters:
    ///   - key: The localization key
    ///   - comment: Optional comment for the localization
    /// - Returns: Localized string in the user's selected language
    static func localizedString(
        _ key: String,
        comment: String = "",
        language appLanguage: AppLanguage = AppSettings.shared.language
    ) -> String {
        // If system language is selected, use default NSLocalizedString
        if appLanguage == .system {
            return Foundation.NSLocalizedString(key, comment: comment)
        }
        
        // Get the bundle for the specific language
        guard let bundlePath = Bundle.main.path(forResource: appLanguage.rawValue, ofType: "lproj"),
              let bundle = Bundle(path: bundlePath) else {
            // Fallback to default localization
            return Foundation.NSLocalizedString(key, comment: comment)
        }
        
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }
}

// The app lets readers choose a language independently of their device.
// Use the same selection for Foundation strings as for SwiftUI's locale.
func NSLocalizedString(_ key: String, comment: String) -> String {
    LocalizationHelper.localizedString(key, comment: comment)
}
