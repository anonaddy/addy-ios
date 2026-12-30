# Changelog
 
## [v2.7.4] - 2026-12-30

**Added**
- **Offer Notification Toggle**: Added a "Notify me about offers" toggle (off by default) in Account Notifications settings to opt in or out of `Offer` category notifications.

**Fixed & Improved**
- **AltStore / Resigned IPA Login Fix**: Added automatic fallback to the app's default Keychain and `UserDefaults` when the App Group entitlement is unavailable after resigning (#9).
- **Resizable Description Sheets**: Made description edit sheets resizable (`.medium` / `.large`) and auto-growing up to 15 lines (#106).

## [v2.7.3] - 2026-12-19

**Added**
- **Confirm Alias Deactivation**: Added an optional "Confirm alias deactivation" setting in App Settings to prevent accidentally deactivating aliases.
- **Watch Alias Notification Descriptions**: Added a "Show description instead of alias" option in Watch Alias settings so notifications can display the alias description instead of the alias address.
- **Rule Match Options**: Added `contains word` and `does not contain word` string match options for rules.
- **API Model Updates**: Added `custom_alias_random_characters`, `custom_alias_random_length`, `custom_alias_random_charset` to `UserResource`, and `aliases` to `Domains`.

**Fixed & Improved**
- **Include Deleted in "All" Filter**: Searching or filtering aliases with "All" selected now includes deleted aliases, matching the web app.
- **Minimum Instance Version**: Updated minimum supported addy.io instance version to 1.7.5.

## [v2.7.2] - 2026-11-27

**Added**
- **Update Expired API Keys**: When your API key is expired or revoked, the splash screen now offers an "Update API key" option so you can sign in again without resetting the app.
- **Account & Instance Validation**: Updating your API key (via API key, QR code, or login with MFA) now verifies it belongs to the same account and instance, preventing accidental account switches.

**Fixed & Improved**
- **Find Alias Shortcut**: The Find Alias shortcut now opens the app, dismisses any open sheets, and navigates directly to the found alias (#58).
- **QR Code Scanning**: Fixed duplicate sign-in attempts while a scanned QR code is being processed.
- **Clearer Expiry Warnings**: Updated API key and certificate expiry warnings to reflect that the app no longer resets when they expire.
- **Dependency Updates**: Updated FeedKit to 10.10.3.
- Performance enhancements and other improvements for a smoother experience.

## [v2.7.1] - 2026-10-27

**Added**
- **iPad & Foldable Split Views**: Master-detail layouts on iPad and foldable devices (iPhone Duo) for aliases, recipients, usernames, domains, rules, failed deliveries, and settings.
- **Custom Domain Alias Limits**: Added options to automatically restrict sends and replies on newly created aliases under custom domains.
- **System Status Health Check**: Connection failure diagnostics on splash screen via status.addy.io to notify users of active incidents or maintenance.
- **Webhook Action Support**: Added webhook rule action support to trigger external webhooks when rule conditions match, with direct access to web-app documentation.
- **Registration Email Verification**: Added an email verification sheet outlining account restrictions and prohibited actions prior to completing registration.

**Fixed & Improved**
- **Fold/Unfold State Persistence**: Preserved active selections and navigation stack when folding or unfolding on foldable devices (iPhone Duo).
- **Optimized Toolbars**: Removed redundant failed delivery toolbar indicators on regular-width layouts where sidebar navigation already displays direct badges.
- **Smart Rule Saving**: Rule editing save button now activates only when modifications are made.
- **Tab Navigation Crash**: Fixed an issue where switching tabs or navigating on iPad/iPhone could result in a nil object crash (#57).
- **Minimum Instance Version**: Updated minimum supported addy.io instance version to 1.7.4.
- Performance enhancements and other improvements for a smoother experience.

## [v2.7.0] - 2026-10-03

**Highlights**
- **iOS 27 Support**: Full compatibility, refinements, and optimizations for iOS 27.
- **Client Certificate Expiry Warnings**: Proactive background checks and notifications alert you before your self-hosted client mTLS certificates expire.
- **Siri & Spotlight Search**: Search for aliases directly from iOS Spotlight on your Home Screen or Lock Screen by email, description, domain, recipients, or labels, and tap any result to jump directly to its detail view.
- **Bulk Alias Management**: Multi-select aliases to activate, deactivate, pin, unpin, assign labels, update recipients, delete, restore, or forget aliases in bulk with real-time feedback.
- **Domain Sending Verification**: Check your custom domain DNS and mail delivery configuration directly within domain settings.
- **Instant Blocklist Deep Links**: Deep link support to block senders or domains directly (`addy://blocklist?sender=...` or `?domain=...`), plus one-tap blocking from failed deliveries.
- **iOS 26+ Liquid Glass Styling**: Modern glass aesthetic applied across ChipViews and label/sorting chips.
- **Watched Alias Badges**: Restored the dedicated watched alias indicator in alias rows and multi-selection sheets.
- **Custom SSL Certificate Support**: Full support for self-hosted instances using custom SSL certificates and certificate password configuration (#52).

**Fixed & Improved**
- **Modernized Networking & Architecture**: Replaced legacy callback-based network layer with a high-performance async/await API client and 10 dedicated domain repositories.
- **OpenAPI Alignment**: Aligned alias update, bulk operations, and paginated endpoints with the official addy.io OpenAPI specification.
- **Smoother UI Performance**: Migrated ViewModels and background workers to `@MainActor` with structured concurrency, eliminating UI lag and improving memory efficiency.
- **Unified Label Selection**: Streamlined and standardized label selection sheets across alias creation, editing, and bulk management.
- **Enhanced Extensions**: Refactored Share Extension and Statistics Widget with localized strings, optimized caching, and memory safety improvements.
- Added quarantine action for custom rules.
- Added newsletter signup checkbox on registration form.
- Added confirmation dialog when tapping filter tiles on Home page.
- Added local network permissions for self-hosted instances.
- Updated minimum supported addy.io instance version to 1.7.3.
- Performance enhancements and other improvements for a smoother experience.

**What’s new in addy.io for Apple Watch 1.1.8**

**Added**
- Modernized alias creation flow with dedicated ViewModel and responsive state management.
- Harmonized App Intents (`CreateNewAliasIntent`, `CreateNewCustomAliasIntent`) and App Shortcuts for both iOS and watchOS.
- Direct notification action to view Apple Watch logs.

**Fixed & Improved**
- Improved Apple Watch connectivity syncing and reliable communication with the companion iOS app.
- Performance enhancements and other improvements for a smoother experience.

## [v2.6.0] - 2026-08-16

**Added**
- Support for Family Plans: Share custom domains with family plan members
- Added new rule conditions (from name, headers, catch-all status, attachments, spam status, DMARC validation, email size, forwarded count)
- Added new rule actions (add label, remove label, set alias description, deactivate alias, delete alias)

**Fixed & Improved**
- Updated minimum supported addy.io instance version to 1.7.2
- Performance enhancements and other improvements for a smoother experience

## [v2.5.0] - 2026-07-30

**Added**
- Support for mTLS, protect your self-hosted instanced the right way!
- Added NATO view! Simply rotate your iPhone to landscape when viewing an alias to show it clearly to the cashier.
- Add the sender's email or domain to the blocklist on your account straight from a rule-action

**Fixed & Improved**
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.7**

**Added**
- Support for mTLS, protect your self-hosted instanced the right way!

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.4.0] - 2026-07-15

**Added**
- Support for labels, allowing you to organize and color-code your aliases.
- You can now activate and deactivate recipients directly within the app.

**Fixed & Improved**
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.6**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.3.5] - 2026-06-05

### addy.io

**Added**
- Support for adding and changing the description on recipients

## [v2.3.4] - 2026-05-30

### addy.io

**Fixed & Improved**
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.5**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.3.3] - 2026-05-24

### addy.io

**Fixed & Improved**
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.4**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.3.2] - 2026-05-07

### addy.io

**Fixed & Improved**
- Added support for blocklist pagination
- Added support for blocklist filtering
- Added support for searching through blocklist items
- Added support for filtering failed deliveries for inbound quarantined
- Reworked logic for counting failed deliveries
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.3**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.3.0] - 2026-04-12

### addy.io

**Added**
- Support for the new ‘inbound rejection’ feature

**Fixed & Improved**
- Completely redesigned the failed delivery view
- Redesigned blocklist UI
- Added the option to only be notified for inbound or outbound failed deliveries
- Performance enhancements and other improvements for a smoother experience

**What’s new in addy.io for Apple Watch 1.1.1**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.2.0] - 2026-03-23

### addy.io

**Added**
- Support for pinning and unpinning aliases

**Fixed & Improved**
- Fixed an issue where removing PGP keys and signatures states did not properly reflects the backend fields
- Performance enhancements and other improvements for a smoother experience

**addy.io for Apple Watch 1.1.0**

**Added**
- Support for pinning and unpinning aliases

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience

## [v2.1.0] - 2026-03-09

### addy.io

**Added**
- Support for the new blocklist feature

**Fixed & Improved**
- Performance enhancements and other improvements for a smoother experience

**addy.io for Apple Watch 1.0.2**

**Fixed & Improved**  
- Performance enhancements and other improvements for a smoother experience


## [v2.0.1] - 2026-02-15

*What time is it?*  
Let me check my... **Apple Watch 🍎⌚️!**

**Introducing the Apple Watch Companion App**

With the addy.io app on your Apple Watch, you can quickly check your alias statistics and effortlessly create new aliases.

### addy.io

**Added**  
- Support for the Apple Watch companion app  
- Support for new alias formats  

**Fixed & Improved**  
- New subject placeholder hints when adding a new action  
- Performance enhancements and other improvements for a smoother experience  

### addy.io for Apple Watch (1.0.1)

**Features**  
- Create aliases  
- Enable & disable aliases  
- Favorite aliases  
- Send logs to the main app


## [v1.4.3] - 2026-01-21

### addy.io

**Added**
- Added support for new 'Remove PGP Keys for a Specific Recipient' and 'Remove PGP Signatures for a Specific Recipient' features

**Fixed/Improved**
- Performance improvements and other things to make the app even smoother


## [v1.4.2] - 2026-01-08

### addy.io

**Fixed/Improved**
- Performance improvements and other things to make the app even smoother


## [v1.4.1] - 2025-12-13

### addy.io

**Fixed/Improved**
- Performance improvements and other things to make the app even smoother


## [v1.4.0] - 2025-09-27

### addy.io

**Liquid Glass Activated!**
- On iOS 26 the UI is now so smooth, you might accidentally slide right off the app. Use caution—hold your device with two hands for extra grip. For pre-iOS26 devices all buttons and tabs are now in the same place.

**Fixed/Improved**
- Performance improvements and other things to make the app even smoother


## [v1.3.4] - 2025-07-25

### addy.io

**Added**

- Added the ability to resend failed deliveries
- Added the ability to create aliases with the "custom" domain format on shares aliases

**Fixed/Improved**

- Improved readability error messages when something goes wrong
- Performance improvements and other things to make the app even smoother


## [v1.3.3] - 2025-06-22

### addy.io

**Fixed/Improved**

- Minor string fixes
- Performance improvements and other things to make the app even smoother

## [v1.3.2] - 2025-06-03

### addy.io

**Fixed/Improved**

- Fixed an issue where ending your search with a whitespace resulted in an error
- Fixed an issue where it was not possible to subscribe through the app
- Performance improvements and other things to make the app even smoother

## [v1.3.1] - 2025-06-01

### addy.io

**Fixed/Improved**

- Updated dependencies
- You can now set the description of a new alias through the Shortcuts app
- Performance improvements and other things to make the app even smoother

## [v1.3.0] - 2025-04-10

### addy.io

**Added**

- Added support for the new "Restrict replies/sends to attached recipients" feature

**Fixed/Improved**

- Updated dependencies
- Deleted aliases will now display their deletion time in the aliases overview, distinguishing them from inactive aliases
- Performance improvements and other things to make the app even smoother

## [v1.2.1] - 2025-02-20

### addy.io

**Added**
- Added the ability to only copy the email addresses when sending mail from the app

## [v1.2.0] - 2025-02-01

### addy.io

**Added**
- Added the ability to change the default tab to open on app launch
- Added the ability to download failed deliveries (if enabled)

**Fixed/Improved**
- Improve wording of dates in alias list

## [v1.1.6] - 2024-12-29

### addy.io

**Fixed/Improved**
- Added “Created at” and “Updated at” values to the alias management page

## [v1.1.5] - 2024-12-01

### addy.io

**Fixed/Improved**
- Fixed the monthly bandwidth limit progress bar not being updated

## [v1.1.4] - 2024-11-17

### addy.io

**Fixed/Improved**
- Fixed the API Key not being recognized in the setup

## [v1.1.3] - 2024-11-12

### addy.io

**Fixed/Improved**
- Fixed a crash when editing a rule containing a deleted recipient
- Allow for refreshing every page in the app
- Optimized refresh token flow by locking in the username
- Check if a refreshed token belongs to the same account
- A new option has been added allowing users to review the app directly from the settings menu

## [v1.1.2] - 2024-10-14

### addy.io

**Fixed/Improved**
- Fixed an issue where rules would not load under certain conditions

## [v1.1.1] - 2024-10-07

### addy.io

**Fixed/Improved**
- Minor string changes in the QR scanning flow after feedback from the community
- Minor string changes in rules editor to keep consistency with the Android app
- Better error handling
- Added links to the addy.io project in the app settings
- Changed legal links to addy.io website instead of Github

## [v1.1.0] - 2024-10-05

### addy.io

🚀 **Launch Day!** - We've blasted off into the iOS universe with addy.io app for iOS and iPadOS!

- **Core Functionality Unleashed**: 
  - Organize your aliases, domains, recipients, rules and more like a pro...
  - Enjoy app exclusive features such as watching aliases, Siri and Shortcuts integration and many, many more!

- **Design & Aesthetics**: 
  - Feast your eyes on our minimalist design. Because who needs clutter when you have clean lines and a splash of color?
  - Dark mode for those nocturnal productivity bursts or just because it looks cool.

- **User Experience**: 
  - Swipe, tap, and maybe even double-tap (just for fun) your way through the addy.io app. It's like dancing, but with less chance of stepping on someone's toes.
  
- **Privacy & Security**: 
  - Your data is more secure than your grandma's secret cookie recipe. We've got the locks, the bolts, and the digital dogs guarding your info.

- **Bugs**: 
  - We've squashed some, but let's be real, some might still be lurking. Report them, and we'll turn them into features... or at least fix them.

- **Future Promises**: 
  - This is just the beginning. Expect updates, enhancements, and maybe even a feature you didn't know you needed but can't live without.

**Thank you for joining us on this journey!** Let's make organizing life's little details not just bearable, but actually kind of fun. 

Stay tuned, stay organized, and keep those addy.io vibes alive! 🌟
