# LocationWorkTracker

An iPhone app for Texas residents who file California non-resident income taxes. Automatically logs your location (state/country) twice daily and lets you mark each day as a work day or day off. At tax time, exports a CSV and apportionment ratio for Form 540NR.

## How It Works

- **Morning ping (~8 AM)** and **evening ping (~8 PM)**: the app silently checks your GPS location and reverse-geocodes it to a state/country name using Apple's CLGeocoder
- **Work toggle**: mark each day as working or not working
- **Export**: generates a CSV with every logged day plus a California apportionment ratio (`CA work days ÷ total work days`) for income pro-ration

## California Tax Context

California taxes income earned while you are physically present in California, even if you are a resident of another state. The apportionment ratio computed by this app can be used on **Form 540NR** (California Nonresident or Part-Year Resident Income Tax Return) to determine your California-source income.

---

## Xcode Setup

This repo contains Swift source files only — no `.xcodeproj`. Follow these steps to open in Xcode:

### 1. Create a new Xcode project

1. Open Xcode → File → New → Project
2. Choose **iOS → App**
3. Set:
   - Product Name: `LocationWorkTracker`
   - Bundle Identifier: `com.yourname.locationworktracker`
   - Interface: SwiftUI
   - Language: Swift
   - Storage: None *(we'll add SwiftData manually)*
4. iOS Deployment Target: **17.0**

### 2. Replace generated files with this repo's source

1. Delete the generated `ContentView.swift` and `<AppName>App.swift` from Xcode
2. Drag the `LocationWorkTracker/` folder from this repo into your Xcode project target, checking **Copy items if needed** and **Add to target**
3. Delete the generated `Info.plist` entries that conflict and use the one from `Resources/Info.plist`

### 3. Add capabilities in Xcode

In your target's **Signing & Capabilities** tab, add:

| Capability | Settings |
|---|---|
| **Background Modes** | Check: Background fetch, Background processing, Location updates |
| *(No other capabilities needed)* | |

### 4. Update Bundle Identifier

The BGTask identifier in `BackgroundTaskService.swift` is `com.locationworktracker.locationping`. Your bundle ID must share the same prefix. Either:
- Use bundle ID `com.locationworktracker` (or any prefix), or
- Update the task identifier string in `BackgroundTaskService.swift` to match your bundle ID

### 5. Build and run on a physical device

Location permission and background tasks do not work fully in the iOS Simulator. Test on a real iPhone.

---

## Testing Background Tasks

After launching the app on device, you can simulate a background task in Xcode's debug console:

```
e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"com.locationworktracker.locationping"]
```

You should see the morning or evening slot record appear in the **Today** tab.

---

## Project Structure

```
LocationWorkTracker/
  App/
    LocationWorkTrackerApp.swift   @main entry, ModelContainer setup
    AppDelegate.swift              BGTask handler registration
  Models/
    DayRecord.swift                One record per calendar day
    LocationReading.swift          AM or PM location ping
    AppSettings.swift              User preferences (ping times, states)
  Services/
    LocationService.swift          CLLocationManager + CLGeocoder (async/await)
    BackgroundTaskService.swift    BGAppRefreshTask scheduling
    NotificationService.swift      Missed-ping reminders
    ExportService.swift            CSV + TaxYearSummary generation
  Views/
    ContentView.swift              TabView root
    TodayView.swift                Today's AM/PM status + work toggle
    HistoryView.swift              Month-grouped log of all days
    DayDetailView.swift            Single-day detail + manual override
    ExportView.swift               Tax summary + CSV export
    SettingsView.swift             Permissions, ping times, tax config
    Components/
      LocationStatusCard.swift
      WorkToggleRow.swift
      StatSummaryCard.swift
  Resources/
    Info.plist
LocationWorkTrackerTests/
  DayRecordTests.swift
  ExportServiceTests.swift
```

---

## Location Permission Strategy

The app uses a layered approach to handle iOS background limitations:

1. **Always authorization** → BGAppRefreshTask fires automatically at ~8 AM and ~8 PM
2. **When In Use only** → Local notification reminds you to open the app; foreground catch-up records the location when you tap through
3. **Denied** → Manual "Ping Now" buttons on the Today screen; Settings tab links to iOS Settings

The app will work with any permission level — Always authorization simply makes it fully automatic.

---

## Privacy

All data is stored locally on your device using SwiftData (SQLite). Nothing is sent to any server. The exported CSV goes wherever you choose to share it (AirDrop, email, Files app, etc.).
