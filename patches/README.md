# Patches

Each `.patch` file is applied on top of the pinned Chromium checkout by
`../apply.sh`, in filename order. Nothing here is a fork: the tree is fetched
from `chromium.googlesource.com` at build time and patched in place.

Rules:

- One feature per patch, numbered `NNNN-short-name.patch`.
- Generate with `git format-patch` or `git diff >`-style output from a real
  checkout, never hand-edited hunks.
- Keep patches small and rebasable. Every Chromium stable bump (every 2-4
  weeks) requires the series to apply cleanly; `upstream-watch` opens an issue
  when it does not.
- No code copied from other browsers. Aerium (GPL-3.0) is used only as an
  architectural reference; our patches are written from scratch so this
  repository stays BSD-3-Clause.
- A patch that is no longer applied moves to `../patches-disabled/`. Numbers
  there are historical and may repeat; they are never applied.

Current series (subject line of each patch):

- `0001-brand-the-launcher-label` - Brand the launcher label
- `0002-allow-user-downloaded-crx` - Allow installing a CRX the user downloaded
- `0003-omnibox-without-vector-icons` - Build the omnibox without desktop vector icons
- `0004-searchbox-without-vector-icons` - Build the searchbox without desktop vector icons
- `0008-disable-android-gpu-sandbox-feature` - Do not force-enable the experimental Android GPU sandbox
- `0009-apply-switches-before-feature-list` - Apply command line switches before the feature list is initialized
- `0010-allow-es-version-fallback` - Let the info collection context fall back to a lower ES version
- `0011-guard-the-extensions-menu-entry` - Do not dereference a missing extensions toolbar coordinator
- `0012-extensions-container-on-phone-toolbar` - Give the phone toolbar an extensions container
- `0013-anchor-extensions-ui-on-the-real-toolbar` - Anchor the extensions UI on whatever toolbar is in the window
- `0014-open-popups-for-unpinned-extensions` - Open action popups for extensions that are not pinned
- `0016-phone-omnibox-and-controls-lock` - Keep the phone omnibox and lock browser controls while accessibility is on
- `0019-default-address-bar-at-the-bottom` - Default the address bar to the bottom of the screen
- `0021-address-bar-always-visible-setting` - Add an address bar always-visible switch
- `0022-address-bar-visibility-strings` - Add the address bar visibility strings
- `0023-address-bar-visibility-preference` - Wire the address bar visibility switch to its preference
- `0024-keep-address-bar-visible` - Refresh the controls lock when the address bar preference changes
- `0025-apply-address-bar-visibility-preference` - Apply the address bar visibility preference to the controls lock
- `0026-launcher-icon` - Use the project icon at the launcher densities
- `0027-launcher-icons-dark-color` - Add dark, color and doodle launcher icons with previews
- `0029-in-app-brand-icon` - In-app brand marks follow the selected launcher icon
- `0030-autofill-with-google-service` - Use the Android autofill provider even when it is Google
- `0031-add-account-without-account-manager` - Stop crashing when adding an account to the device
- `0034-local-password-store-android` - Build the local password store on Android
- `0035-enable-create-login-database` - Enable CreateLoginDatabase on Android
- `0036-use-built-in-password-store` - Use the built-in password store on Android
- `0037-local-password-settings-service` - Use the local password settings service on Android
- `0038-keep-local-login-database` - Keep the local login database on Android
- `0039-provide-affiliation-service-on-android` - Provide the affiliation service for the local store on Android
- `0040-restore-password-manager-ui` - Restore the mobile password manager UI on Android
- `0041-wire-password-manager-ui` - Wire the password manager UI into the Android build
- `0042-disable-startup-window-policy` - Disable the desktop-android startup window policy
- `0043-restore-last-session-by-default` - Restore the last session by default on Android
- `0044-move-icon-row-to-menu-footer` - Move the app-menu icon row to a fixed footer
- `0045-start-on-last-active-tab` - Resume the last tab instead of the startup NTP home surface
- `0046-android-keystore-password-encryption` - Encrypt saved passwords with an Android Keystore protected key
- `0047-toolbar-on-top-for-side-panel` - Keep the toolbar on top where a side panel can show
- `0048-orientation-lock` - Add a user orientation lock with a three-finger swipe
- `0049-side-panel-margin-from-applied-height` - Take the side panel top margin from the applied top controls height
- `0050-smaller-page-zoom-levels` - Offer page zoom levels down to 10%
