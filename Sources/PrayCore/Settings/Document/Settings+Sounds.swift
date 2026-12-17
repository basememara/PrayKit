//
//  Settings+Sounds.swift
//  PrayCore
//
//  Created by Basem Emara on 2026-10-11.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation.NSURL
import ZamzamCore

public extension Settings {
    /// Whether every prayer sound and reminder is off and no iqama time is set, so nothing is scheduled.
    var isPrayerSoundsDisabled: Bool {
        notificationSounds.rawValue.allSatisfy { $0.value == .off }
            && !hasReminders
            && iqamaTimes.isEmpty
    }

    /// A reminder is off only at a time of 0.
    private var hasReminders: Bool {
        Prayer.allCases.contains { preAdhanMinutes[$0] > 0 } || preAdhanMinutes.imsak > 0 || duhaReminder != nil
    }

    /// The sound a prayer's reminder plays. A reminder is turned off by its time, so a sound of Off, which an earlier
    /// version could save and sync, plays the prayer's default.
    func reminderSound(for prayer: Prayer) -> NotificationSound {
        reminderSounds[prayer].flatMap { $0 == .off ? nil : $0 } ?? Settings().reminderSounds[prayer] ?? .default
    }

    /// Turns every prayer's sound off, and every reminder off by its time, since a reminder sound has no Off.
    mutating func disablePrayerSounds() {
        Prayer.allCases.forEach {
            notificationSounds[$0] = .off
        }

        preAdhanMinutes = PreAdhanMinutes(rawValue: [:])
        duhaReminder = nil
        iqamaTimes = IqamaTimes()
    }

    /// Whether a prayer's notification makes no sound: silent, off, or never set.
    func isMuted(_ prayer: Prayer) -> Bool {
        notificationSounds[prayer].map { [.silent, .off].contains($0) } ?? true
    }

    /// Muted with the mute switch, which remembers the sound to bring back, rather than set silent in a picker.
    func isMutedForNow(_ prayer: Prayer) -> Bool {
        isMuted(prayer) && soundsBeforeMute[prayer] != nil
    }

    /// Mutes a prayer to silent, or unmutes it to the sound it had before; the adhan for an obligatory prayer
    /// and a tone for the rest when there is none.
    mutating func setMuted(_ isMuted: Bool, for prayer: Prayer) {
        guard self.isMuted(prayer) != isMuted else { return }

        if isMuted {
            soundsBeforeMute[prayer] = notificationSounds[prayer]
            notificationSounds[prayer] = .silent
        } else {
            notificationSounds[prayer] = soundsBeforeMute[prayer] ?? (prayer.isObligation ? .adhan : .tone)
            soundsBeforeMute[prayer] = nil
        }
    }

    /// Sets the sound a prayer's notification plays, as chosen in a picker, so a later unmute brings back what
    /// was picked last rather than what played before an earlier mute.
    mutating func setSound(_ sound: NotificationSound, for prayer: Prayer) {
        notificationSounds[prayer] = sound
        soundsBeforeMute[prayer] = nil
    }

    /// The sound file a prayer's notification plays, by name: the short adhan when it plays the adhan (a random one
    /// for a shuffle), `nil` when it makes no sound.
    func notificationSoundFile(for prayer: Prayer) -> String? {
        let sound = notificationSounds[prayer] ?? .off
        guard case .adhan = sound else { return sound.file }
        return (notificationAdhan[prayer] ?? .alAqsa).file(for: .short)
    }

    /// Every sound file the notifications can play without the app, by name, so a device can have them on hand;
    /// a shuffled adhan adds none, since it draws only from the adhans already on the device.
    var notificationSoundFiles: Set<String> {
        let prayers = Prayer.allCases
            .filter { notificationSounds[$0] != .adhan || notificationAdhan[$0] != .shuffle }
            .compactMap(notificationSoundFile(for:))

        let reminders = Prayer.allCases.compactMap { reminderSound(for: $0).file }
        let duha = duhaReminder == nil ? nil : duhaSound.file
        let iqama = iqamaTimes.isEmpty ? nil : iqamaReminders.sound.file

        return Set(prayers + reminders + [duha, iqama].compactMap(\.self))
    }

    /// Every sound file an app playing the full adhan by itself plays at prayer time, by name, so a device can have
    /// them on hand; a shuffled adhan adds none, as with the notifications.
    var fullAdhanSoundFiles: Set<String> {
        guard isFullAdhanEnabled else { return [] }

        let adhans = Prayer.allCases
            .filter { playsFullAdhan(for: $0) && notificationAdhan[$0] != .shuffle }
            .map(adhanFile(for:))

        return Set(adhans + [adhanDuaa.file, NotificationSound.takbeerEid.file].compactMap(\.self))
    }

    /// The adhan the user chose for a prayer, in the length that prayer uses; Al-Aqsa when none is chosen.
    func adhanURL(for prayer: Prayer) -> URL? {
        URL.sound(named: adhanFile(for: prayer))
    }

    private func adhanFile(for prayer: Prayer) -> String {
        (notificationAdhan[prayer] ?? .alAqsa).file(for: prayer == .fajr ? .fajr : .long)
    }

    /// Only an obligatory prayer whose sound is the adhan.
    func playsFullAdhan(for prayer: Prayer) -> Bool {
        prayer.isObligation && notificationSounds[prayer] == .adhan
    }

    func silencingAdhans() -> Settings {
        var settings = self
        Prayer.allCases.filter(playsFullAdhan).forEach { settings.notificationSounds[$0] = .silent }
        return settings
    }

    /// Looks through the next day's prayers too, so after Isha it finds tomorrow's Fajr.
    func nextAdhan(after date: Date, in day: PrayerDay) -> PrayerTime? {
        (day.times + day.tomorrow)
            .filter { playsFullAdhan(for: $0.type) && $0.dateInterval.start > date }
            .min { $0.dateInterval.start < $1.dateInterval.start }
    }

    /// An alarm rings at a prayer's reminder time, so it needs one.
    func ringsAlarm(for prayer: Prayer) -> Bool {
        alarms.contains(prayer) && preAdhanMinutes[prayer] > 0
    }

    /// The alarms to ring after `date`, leaving out the one skipped.
    func alarmTimes(in days: [PrayerDay], after date: Date) -> [PrayerAlarm] {
        allAlarmTimes(in: days, after: date).filter { !isSkipped($0) }
    }

    /// The first alarm after `date`, skipped or not, and of `prayer` when one is given:
    /// the one Skip Next Alarm skips, or brings back.
    func nextAlarm(in days: [PrayerDay], after date: Date, of prayer: Prayer? = nil) -> PrayerAlarm? {
        allAlarmTimes(in: days, after: date)
            .filter { prayer == nil || $0.prayer == prayer }
            .min { $0.date < $1.date }
    }

    /// Whether an alarm is skipped. A skip names its prayer and roughly its time, so it still holds when the alarm
    /// moves a little (an adjustment, a new reminder time) and never reaches the same prayer on another day.
    func isSkipped(_ alarm: PrayerAlarm) -> Bool {
        skippedAlarms.contains { $0.isSkip(of: alarm) }
    }

    /// Skips an alarm or brings it back, leaving every other alarm's skip alone;
    /// skips for alarms long past are dropped.
    mutating func setSkipped(_ isSkipped: Bool, for alarm: PrayerAlarm, at now: Date) {
        skippedAlarms = skippedAlarms.filter { $0.date > now - PrayerAlarm.skipReach && !$0.isSkip(of: alarm) }
        if isSkipped {
            skippedAlarms.insert(alarm)
        }
    }

    /// A prayer time's alarm, at its reminder time, or `nil` when it rings none.
    func alarm(for prayerTime: PrayerTime) -> PrayerAlarm? {
        guard ringsAlarm(for: prayerTime.type) else { return nil }
        return PrayerAlarm(prayer: prayerTime.type, date: prayerTime.dateInterval.start - .minutes(preAdhanMinutes[prayerTime.type]))
    }

    private func allAlarmTimes(in days: [PrayerDay], after date: Date) -> [PrayerAlarm] {
        days.flatMap(\.times)
            .compactMap(alarm(for:))
            .filter { $0.date > date }
    }

    /// The adhan a prayer plays in full, then the duaa after it when chosen and, on Eid, the takbeerat; empty when
    /// the prayer has no adhan file.
    func adhanPlaylist(for prayer: Prayer, at date: Date, timeZone: TimeZone) -> [URL] {
        guard let adhan = adhanURL(for: prayer) else { return [] }
        let isEid = date.isEid(offset: hijriDayOffset, timeZone: timeZone)
        return [adhan] + [adhanDuaa.fileURL, isEid ? NotificationSound.takbeerEid.fileURL : nil].compactMap(\.self)
    }

    /// The playlist of the prayer under way at `date`: Sunrise's once Fajr ends, and Maghrib's without a day to go by.
    func adhanPlaylist(at date: Date, in day: PrayerDay?, timeZone: TimeZone) -> [URL] {
        adhanPlaylist(for: day?.current(at: date)?.type ?? .maghrib, at: date, timeZone: timeZone)
    }
}
