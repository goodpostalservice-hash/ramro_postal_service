# Local compatibility patches

This directory vendors `flutter_mapbox_navigation_plus` 1.0.0 so the Android
fixes remain reproducible after `flutter pub get` or a workstation reinstall.

Local changes:

- Use Mapbox Navigation SDK 2.22.2 NDK 27 artifacts for 16 KB page-size
  support.
- Register the navigation activity's runtime broadcast receivers with
  `ContextCompat.RECEIVER_NOT_EXPORTED`, as required when targeting Android 14
  or newer.
- Scope the internal stop/add-waypoint broadcasts to this application.
- Explicitly mark `NavigationActivity` as non-exported.
- Finish `NavigationActivity` directly from the close button instead of first
  returning to Mapbox's route-preview screen.
- Restore the removed Gson collection-type bridge required by Mapbox SDK
  Services 7.1.0 while allowing the app to use current Gson releases.
- Complete navigation method-channel calls and clean up cancelled event
  subscriptions so repeated sessions do not leak.

Do not edit the copy under `.pub-cache`; make future plugin changes here.
