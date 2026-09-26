# Implementation Plan - Full App Multi-Language Support

This plan outlines the steps to implement consistent multi-language support across the entire app, ensuring language preference persists from the `WelcomePage` throughout the user session.

## Proposed Changes

### [LanguageProvider](file:///D:/gramin_vaidya/lib/language_provider.dart)
- **Consolidate Translations**: Merge all localized strings from `CategoriesPage` and other hardcoded sources into the central `_localizedValues` map.
- **Add Missing Keys**: Include all strings identified during research (e.g., feedback messages, labels, button texts).
- **Standardize Keys**: Use a consistent naming convention (snake_case) for all translation keys.

### [WelcomePage](file:///D:/gramin_vaidya/lib/welcome_page.dart)
- Replace all hardcoded strings with `_t()` calls.
- Ensure the language dropdown correctly updates the `LanguageProvider`.

### [CategoriesPage](file:///D:/gramin_vaidya/lib/categories_page.dart)
- Remove internal `_localizedValues` and `_t` method.
- Use `Provider.of<LanguageProvider>(context).translate()` via a standard `_t()` helper.

### [LoginScreen](file:///D:/gramin_vaidya/lib/login_screen.dart)
- Refactor all hardcoded UI strings and feedback messages (SnackBars) to use `_t()`.

### [AshaHomeScreen](file:///D:/gramin_vaidya/lib/asha_home_page.dart) & [UserHomeScreen](file:///D:/gramin_vaidya/lib/user_home_page.dart)
- Systematically replace all remaining hardcoded strings in both mobile and desktop layouts.
- Update internal child widgets (like `_buildStatCard`, `_buildRequestRow`, etc.) to use translated strings.

### Other Pages
- Review and update `SettingsPage`, `HistoryPage`, `HelpPage`, etc., to ensure 100% translation coverage.

## Verification Plan

### Automated Tests
- I'll check that `LanguageProvider.translate` returns expected values for given keys.

### Manual Verification
1.  Open the app and land on `WelcomePage`.
2.  Select "Hindi" from the dropdown.
3.  Verify the welcome text and button change to Hindi.
4.  Navigate to `CategoriesPage` and verify roles are in Hindi.
5.  Login and navigate through `AshaHomeScreen` or `UserHomeScreen`.
6.  Verify that all menus, stats, and buttons are consistently in Hindi.
7.  Change language in settings/sidebar and verify the entire UI updates immediately.
8.  Restart the app and verify the last selected language is remembered.
