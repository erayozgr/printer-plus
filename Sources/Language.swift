import Foundation

// The macOS Region setting controls the app language, independently of preferred languages.
enum AppLanguage {
  static func isTurkish(_ locale: Locale) -> Bool {
    locale.region?.identifier == "TR"
  }
  static let turkish = isTurkish(.current)
}

func localized(_ english: String, _ turkish: String) -> String {
  AppLanguage.turkish ? turkish : english
}
