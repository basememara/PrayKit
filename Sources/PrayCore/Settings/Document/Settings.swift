//
//  Settings.swift
//  PrayCore
//
//  Created by Basem Emara on 2026-10-10.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation

/// The choices a user makes in the app, as one value. A `nil` field is a choice too, such as Duha turned off.
public struct Settings: Codable, Equatable, Sendable {
    // Calculation
    public var calculationMethod: CalculationMethod = .moonsightingCommittee
    public var juristicMethod: Madhab = .standard
    public var fajrDegrees: Double = 0
    public var maghribDegrees: Double = 0
    public var ishaDegrees: Double = 0
    public var elevationRule: ElevationRule?
    /// The method picked by hand, or `nil` while it follows the place.
    public var manualMethod: ManualMethod?

    // Adjustments
    public var adjustmentMinutes: AdjustmentMinutes?
    public var adjustmentElevation: ElevationRule?
    /// Where polar days take their times from.
    public var polarResolution: PolarResolution = .nearestLatitude

    // Location
    public var isGPSEnabled = true
    /// The city picked by hand for the account, where every device calculates while location is off (`DeviceState.place`).
    public var pickedPlace: Place?
    public var geofenceRadius: Double = 75_000

    // Iqama
    public var iqamaTimes = IqamaTimes()
    public var iqamaReminders = IqamaReminders(sound: .iqama, minutes: 20, jumuahMinutes: 60, updateInterval: .off)
    public var isIqamaTimerEnabled = true
    public var isIqamaHidden = false

    // Time
    public var enable24hTimeFormat = false
    public var hijriDayOffset = 0
    public var autoIncrementHijri = true
    public var stopwatchMinutes = 15

    // Notification
    public var snoozeMinutes = 30
    public var preAdhanMinutes = PreAdhanMinutes(
        rawValue: [
            Prayer.fajr.rawValue: 0,
            Prayer.sunrise.rawValue: 20,
            Prayer.dhuhr.rawValue: 20,
            Prayer.asr.rawValue: 20,
            Prayer.maghrib.rawValue: 20,
            Prayer.isha.rawValue: 20
        ]
    )
    public var duhaReminder: DuhaType?
    public var adhanDuaa: AdhanDuaa = .off

    // Sound
    public var notificationAdhan = NotificationAdhan(
        rawValue: [
            Prayer.fajr.rawValue: .alAqsa,
            Prayer.sunrise.rawValue: .alAqsa,
            Prayer.dhuhr.rawValue: .alAqsa,
            Prayer.asr.rawValue: .alAqsa,
            Prayer.maghrib.rawValue: .alAqsa,
            Prayer.isha.rawValue: .alAqsa
        ]
    )
    public var notificationSounds = NotificationSounds(
        rawValue: [
            Prayer.fajr.rawValue: .adhan,
            Prayer.sunrise.rawValue: .silent,
            Prayer.dhuhr.rawValue: .adhan,
            Prayer.asr.rawValue: .adhan,
            Prayer.maghrib.rawValue: .adhan,
            Prayer.isha.rawValue: .adhan,
            Prayer.midnight.rawValue: .off,
            Prayer.lastThird.rawValue: .off
        ]
    )
    /// The sound each muted prayer had, so unmuting brings it back.
    public var soundsBeforeMute = NotificationSounds(rawValue: [:])
    public var reminderSounds = ReminderSounds(
        rawValue: [
            Prayer.fajr.rawValue: .default,
            Prayer.sunrise.rawValue: .fajrLong,
            Prayer.dhuhr.rawValue: .default,
            Prayer.asr.rawValue: .default,
            Prayer.maghrib.rawValue: .default,
            Prayer.isha.rawValue: .default,
            Prayer.midnight.rawValue: .default,
            Prayer.lastThird.rawValue: .default
        ]
    )
    public var duhaSound: NotificationSound = .default
    public var isPlayOnTapEnabled = true

    // Display
    public var isPrayerAbbrEnabled = false
    public var sunriseAfterIsha = false
    public var appearanceMode: AppearanceMode = .dark
    public var theme: AppTheme = .default

    // Device
    /// Whether this device keeps the place picked during its first-run setup, so setting up a new device never takes
    /// the others off their location. A place picked in settings is the account's (`pickedPlace`).
    public var isPlacePinned = false
    public var prayerActivity: PrayerActivityMode = .off
    public var matchesAppIcon = false
    public var isFullAdhanEnabled = false
    public var alarms: Set<Prayer> = []
    /// Whether clearing one prayer notification leaves the others, for someone who keeps them as a checklist; off,
    /// they all clear together.
    public var clearsOneNotification = false
    /// The alarms skipped without turning their switches off, each on its own, for someone already up before one rings.
    public var skippedAlarms: Set<PrayerAlarm> = []

    public init() {}
}

/// A setting's stable name: its key in the defaults suite and its field name on the wire.
public enum SettingKey: String, CaseIterable, Sendable {
    case calculationMethod
    case juristicMethod
    case fajrDegrees
    case maghribDegrees
    case ishaDegrees
    case elevationRule = "elavationMethod"
    case manualMethod
    case adjustmentMinutes
    case adjustmentElevation
    case polarResolution
    case isGPSEnabled
    case pickedPlace
    case geofenceRadius
    case iqamaTimes
    case iqamaReminders
    case isIqamaTimerEnabled
    case isIqamaHidden
    case enable24hTimeFormat
    case hijriDayOffset
    case autoIncrementHijri
    case stopwatchMinutes
    case snoozeMinutes
    case preAdhanMinutes
    case duhaReminder
    case adhanDuaa
    case notificationAdhan
    case notificationSounds
    case soundsBeforeMute
    case reminderSounds
    case duhaSound
    case isPlayOnTapEnabled
    case isPrayerAbbrEnabled
    case sunriseAfterIsha
    case appearanceMode
    case theme
    case prayerActivity
    case matchesAppIcon
    case isFullAdhanEnabled
    case alarms
    case isPlacePinned
    case clearsOneNotification
    case skippedAlarms
}

public extension SettingKey {
    /// Whether the setting follows the user to their other devices, as its row in the field table says.
    var isSynced: Bool {
        Settings.fields.contains { $0.key == self && $0.isSynced }
    }

    /// The defaults key holding the setting's revision, next to its value.
    var revisionKey: String {
        "\(rawValue)At"
    }
}
