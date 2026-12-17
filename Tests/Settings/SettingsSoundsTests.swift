//
//  SettingsSoundsTests.swift
//  PrayKitTests
//
//  Created by Basem Emara on 2026-10-11.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation
import PrayCore
import Testing

struct SettingsSoundsTests {
    @Test
    func theDefaultsAreNotDisabled() {
        #expect(!Settings().isPrayerSoundsDisabled)
    }

    @Test(arguments: [Settings(), .everyFieldChanged])
    func disablingTurnsEverySoundAndReminderOffAndClearsTheIqamaTimes(settings: Settings) {
        var disabled = settings
        disabled.disablePrayerSounds()

        #expect(disabled.isPrayerSoundsDisabled)
        #expect(disabled.iqamaTimes == IqamaTimes())
        #expect(disabled.preAdhanMinutes.imsak == 0)
        #expect(disabled.duhaReminder == nil)

        Prayer.allCases.forEach { prayer in
            #expect(disabled.notificationSounds[prayer] == .off, "\(prayer)")
            #expect(disabled.preAdhanMinutes[prayer] == 0, "\(prayer)")
        }
    }

    @Test
    func anIqamaTimeKeepsSoundsEnabled() {
        var settings = Settings()
        settings.disablePrayerSounds()
        settings.iqamaTimes = IqamaTimes(fajr: .minutes(20), dhuhr: nil, asr: nil, maghrib: nil, isha: nil, jumuah: nil)

        #expect(!settings.isPrayerSoundsDisabled)
    }

    @Test
    func fajrPlaysItsOwnAdhanLength() {
        var settings = Settings()
        settings.notificationAdhan[.fajr] = .makkah
        settings.notificationAdhan[.dhuhr] = .makkah

        #expect(settings.adhanURL(for: .fajr)?.lastPathComponent == "makkah-fajr.mp3")
        #expect(settings.adhanURL(for: .dhuhr)?.lastPathComponent == "makkah.mp3")
    }

    @Test
    func theAdhanPlaysWithTheDuaaAfterItAndTheTakbeeratOnEid() throws {
        let timeZone = try #require(TimeZone(identifier: "Asia/Riyadh"))
        let calendar = Calendar(identifier: .gregorian, timeZone: timeZone)
        let day = try #require(Date(year: 2026, month: 10, day: 31, hour: 12, calendar: calendar))
        // The second day of Eid al-Fitr 1447
        let eid = try #require(Date(year: 2026, month: 3, day: 21, hour: 12, calendar: calendar))
        var settings = Settings()
        settings.notificationAdhan[.dhuhr] = .makkah
        settings.adhanDuaa = .off

        #expect(settings.adhanPlaylist(for: .dhuhr, at: day, timeZone: timeZone).map(\.lastPathComponent) == ["makkah.mp3"])

        settings.adhanDuaa = .wasilahFadilah
        let duaa = try #require(settings.adhanDuaa.fileURL?.lastPathComponent)
        let takbeer = try #require(NotificationSound.takbeerEid.fileURL?.lastPathComponent)

        #expect(settings.adhanPlaylist(for: .dhuhr, at: day, timeZone: timeZone).map(\.lastPathComponent) == ["makkah.mp3", duaa])
        #expect(settings.adhanPlaylist(for: .dhuhr, at: eid, timeZone: timeZone).map(\.lastPathComponent) == ["makkah.mp3", duaa, takbeer])
    }

    @Test
    func unmutingRestoresTheSoundChosenBeforeMuting() {
        var settings = Settings()
        settings.notificationSounds[.dhuhr] = .chimes

        settings.setMuted(true, for: .dhuhr)
        #expect(settings.isMuted(.dhuhr))
        #expect(settings.notificationSounds[.dhuhr] == .silent)

        settings.setMuted(true, for: .dhuhr)
        settings.setMuted(false, for: .dhuhr)
        #expect(settings.notificationSounds[.dhuhr] == .chimes)
        #expect(settings.soundsBeforeMute[.dhuhr] == nil)
    }

    @Test
    func aSoundPickedWhileMutedReplacesTheOneRemembered() {
        var settings = Settings()
        settings.notificationSounds[.asr] = .chimes
        settings.setMuted(true, for: .asr)

        settings.setSound(.vibrate, for: .asr)
        settings.setSound(.silent, for: .asr)
        settings.setMuted(false, for: .asr)

        #expect(settings.notificationSounds[.asr] == .adhan)
    }

    @Test
    func onlyAPrayerMutedWithTheSwitchIsMutedForNow() {
        var settings = Settings()
        settings.notificationSounds[.dhuhr] = .adhan
        settings.notificationSounds[.asr] = .adhan
        settings.setSound(.silent, for: .maghrib)
        settings.notificationSounds[.isha] = .off

        settings.setMuted(true, for: .dhuhr)
        settings.setMuted(true, for: .asr)
        settings.setSound(.silent, for: .asr)

        #expect(settings.isMutedForNow(.dhuhr))
        #expect(!settings.isMutedForNow(.asr))
        #expect(!settings.isMutedForNow(.maghrib))
        #expect(!settings.isMutedForNow(.isha))

        settings.setMuted(false, for: .dhuhr)
        #expect(!settings.isMutedForNow(.dhuhr))
    }

    @Test
    func unmutingWithNothingRememberedPicksTheDefaultSound() {
        var settings = Settings()
        settings.notificationSounds[.dhuhr] = .off

        settings.setMuted(false, for: .dhuhr)
        settings.setMuted(false, for: .sunrise)

        #expect(settings.notificationSounds[.dhuhr] == .adhan)
        #expect(settings.notificationSounds[.sunrise] == .tone)
    }

    @Test
    func unmutingAPrayerThatIsNotMutedKeepsItsSound() {
        var settings = Settings()
        settings.notificationSounds[.asr] = .beep

        settings.setMuted(false, for: .asr)

        #expect(settings.notificationSounds[.asr] == .beep)
    }

    @Test
    func theAdhanPlayedFollowsThePrayerUnderWay() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let hours: [(Prayer, Double)] = [(.fajr, 5), (.sunrise, 6.5), (.dhuhr, 12), (.asr, 15.5), (.maghrib, 18), (.isha, 19.5)]
        let times = hours.enumerated().map { index, entry in
            let end = index + 1 < hours.count ? hours[index + 1].1 : 29
            return PrayerTime(type: entry.0, dateInterval: DateInterval(start: start + entry.1 * 3600, end: start + end * 3600))
        }
        let day = PrayerDay(date: start, times: times, tomorrow: [])

        var settings = Settings()
        settings.notificationAdhan[.fajr] = .makkah
        settings.notificationAdhan[.sunrise] = .madina
        settings.notificationAdhan[.maghrib] = .cairo

        let fajr = try #require(settings.adhanURL(for: .fajr))
        let sunrise = try #require(settings.adhanURL(for: .sunrise))

        #expect(settings.adhanPlaylist(at: start + 5.5 * 3600, in: day, timeZone: .gmt).first == fajr)
        #expect(settings.adhanPlaylist(at: start + 9 * 3600, in: day, timeZone: .gmt).first == sunrise)
        #expect(settings.adhanPlaylist(at: start + 9 * 3600, in: nil, timeZone: .gmt).first == settings.adhanURL(for: .maghrib))
    }

    @Test
    func theDefaultsPlayTheBundledAdhanAndTones() {
        #expect(Settings().notificationSoundFiles == ["al.aqsa-short.m4a", "tone.m4a", "fajr-long.m4a"])
    }

    @Test
    func duhaAddsItsSoundOnlyWhileItsOn() {
        var settings = Settings()
        settings.duhaSound = .chime

        #expect(!settings.notificationSoundFiles.contains("chime.m4a"))

        settings.duhaReminder = .minutes(30)

        #expect(settings.notificationSoundFiles.contains("chime.m4a"))
    }

    @Test
    func aPrayersNotificationPlaysItsShortAdhanOrItsTone() {
        var settings = Settings()
        settings.notificationAdhan[.dhuhr] = .makkah
        settings.setSound(.alert, for: .asr)

        #expect(settings.notificationSoundFile(for: .dhuhr) == "makkah-short.m4a")
        #expect(settings.notificationSoundFile(for: .asr) == "alert.m4a")
        #expect(settings.notificationSoundFile(for: .sunrise) == nil)
    }

    @Test
    func theNextAdhanSkipsSunriseAndPrayersWithoutTheAdhanThenRollsIntoTomorrow() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let hours: [(Prayer, Double)] = [(.fajr, 5), (.sunrise, 6.5), (.dhuhr, 12), (.asr, 15.5), (.maghrib, 18), (.isha, 19.5)]
        let times = hours.map { PrayerTime(type: $0.0, dateInterval: DateInterval(start: start + $0.1 * 3600, duration: 3600)) }
        let tomorrow = hours.map { PrayerTime(type: $0.0, dateInterval: DateInterval(start: start + ($0.1 + 24) * 3600, duration: 3600)) }
        let day = PrayerDay(date: start, times: times, tomorrow: tomorrow)

        var settings = Settings()
        settings.notificationSounds[.sunrise] = .adhan
        settings.setSound(.alert, for: .asr)
        settings.notificationSounds[.maghrib] = .silent

        #expect(settings.nextAdhan(after: start + 4 * 3600, in: day)?.type == .fajr)
        #expect(settings.nextAdhan(after: start + 5 * 3600, in: day)?.type == .dhuhr)
        #expect(settings.nextAdhan(after: start + 12 * 3600, in: day)?.type == .isha)

        let nextFajr = try #require(settings.nextAdhan(after: start + 20 * 3600, in: day))
        #expect(nextFajr.type == .fajr)
        #expect(nextFajr.dateInterval.start == start + 29 * 3600)

        settings.notificationSounds = NotificationSounds(rawValue: [:])
        #expect(settings.nextAdhan(after: start, in: day) == nil)
    }

    @Test
    func alarmsRingAtTheirReminderTimeOnlyWithOne() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let hours: [(Prayer, Double)] = [(.fajr, 5), (.sunrise, 6.5), (.dhuhr, 12), (.asr, 15.5), (.maghrib, 18), (.isha, 19.5)]
        let days = (0..<2).map { day in
            PrayerDay(
                date: start + Double(day) * 86400,
                times: hours.map { PrayerTime(type: $0.0, dateInterval: DateInterval(start: start + Double(day) * 86400 + $0.1 * 3600, duration: 3600)) },
                tomorrow: []
            )
        }

        var settings = Settings()
        settings.alarms = [.fajr, .sunrise, .dhuhr]
        settings.preAdhanMinutes[.fajr] = 45
        settings.preAdhanMinutes[.sunrise] = 20
        settings.preAdhanMinutes[.dhuhr] = 0

        let alarms = settings.alarmTimes(in: days, after: start + 5 * 3600)

        #expect(alarms == [
            PrayerAlarm(prayer: .sunrise, date: start + 6.5 * 3600 - 20 * 60),
            PrayerAlarm(prayer: .fajr, date: start + 86400 + 5 * 3600 - 45 * 60),
            PrayerAlarm(prayer: .sunrise, date: start + 86400 + 6.5 * 3600 - 20 * 60)
        ])
        #expect(!settings.ringsAlarm(for: .dhuhr))
        #expect(!settings.ringsAlarm(for: .isha))
    }

    @Test
    func skippingTheNextAlarmLeavesOnlyThatOneOut() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let hours: [(Prayer, Double)] = [(.fajr, 5), (.sunrise, 6.5), (.dhuhr, 12)]
        let days = (0..<2).map { day in
            PrayerDay(
                date: start + Double(day) * 86400,
                times: hours.map { PrayerTime(type: $0.0, dateInterval: DateInterval(start: start + Double(day) * 86400 + $0.1 * 3600, duration: 3600)) },
                tomorrow: []
            )
        }

        var settings = Settings()
        settings.alarms = [.fajr, .sunrise]
        settings.preAdhanMinutes[.fajr] = 45
        settings.preAdhanMinutes[.sunrise] = 20

        // Up during Fajr, before the Sunrise alarm: the next one is this morning's Sunrise
        let awake = start + 5.5 * 3600
        let next = try #require(settings.nextAlarm(in: days, after: awake))
        #expect(next == PrayerAlarm(prayer: .sunrise, date: start + 6.5 * 3600 - 20 * 60))
        // Asked for Fajr's, it's tomorrow's, this morning's having rung
        #expect(settings.nextAlarm(in: days, after: awake, of: .fajr) == PrayerAlarm(prayer: .fajr, date: start + 86400 + 5 * 3600 - 45 * 60))

        settings.setSkipped(true, for: next, at: awake)
        #expect(settings.alarmTimes(in: days, after: awake) == [
            PrayerAlarm(prayer: .fajr, date: start + 86400 + 5 * 3600 - 45 * 60),
            PrayerAlarm(prayer: .sunrise, date: start + 86400 + 6.5 * 3600 - 20 * 60)
        ])
        // The skip is still the next alarm, so the control can bring it back
        #expect(settings.nextAlarm(in: days, after: awake) == next)

        // A reminder moved by ten minutes keeps the skip; tomorrow's Sunrise is never skipped by it
        settings.preAdhanMinutes[.sunrise] = 30
        #expect(settings.alarmTimes(in: days, after: awake).map(\.prayer) == [.fajr, .sunrise])
        #expect(settings.alarmTimes(in: days, after: awake).last?.date == start + 86400 + 6.5 * 3600 - 30 * 60)
    }

    @Test
    func aPrayerTimesAlarmIsAtItsReminderTimeAndMatchesItsSkip() throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let sunrise = PrayerTime(type: .sunrise, dateInterval: DateInterval(start: start + 6.5 * 3600, duration: 3600))
        let tomorrowsSunrise = PrayerTime(type: .sunrise, dateInterval: DateInterval(start: start + 86400 + 6.5 * 3600, duration: 3600))
        let dhuhr = PrayerTime(type: .dhuhr, dateInterval: DateInterval(start: start + 12 * 3600, duration: 3600))

        var settings = Settings()
        settings.alarms = [.sunrise, .dhuhr]
        settings.preAdhanMinutes[.sunrise] = 20
        settings.preAdhanMinutes[.dhuhr] = 0

        let alarm = try #require(settings.alarm(for: sunrise))
        #expect(alarm == PrayerAlarm(prayer: .sunrise, date: start + 6.5 * 3600 - 20 * 60))
        // Dhuhr's switch is on, but with no reminder time it rings nothing
        #expect(settings.alarm(for: dhuhr) == nil)

        let tomorrows = try #require(settings.alarm(for: tomorrowsSunrise))
        settings.setSkipped(true, for: alarm, at: start)
        #expect(settings.isSkipped(alarm))
        #expect(!settings.isSkipped(tomorrows))
    }

    @Test
    func eachAlarmIsSkippedOnItsOwn() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let fajr = PrayerAlarm(prayer: .fajr, date: start + 4.25 * 3600)
        let sunrise = PrayerAlarm(prayer: .sunrise, date: start + 6.25 * 3600)
        let tomorrowsFajr = PrayerAlarm(prayer: .fajr, date: start + 86400 + 4.25 * 3600)
        var settings = Settings()

        settings.setSkipped(true, for: sunrise, at: start)
        settings.setSkipped(true, for: fajr, at: start)
        #expect(settings.isSkipped(fajr))
        #expect(settings.isSkipped(sunrise))

        // Bringing one back leaves the other skipped, matched by prayer and roughly its time
        settings.setSkipped(false, for: PrayerAlarm(prayer: .fajr, date: fajr.date + 10 * 60), at: start)
        #expect(!settings.isSkipped(fajr))
        #expect(settings.isSkipped(sunrise))

        // A skip long past is dropped on the next change, so the set never grows
        settings.setSkipped(true, for: tomorrowsFajr, at: start + 86400)
        #expect(settings.skippedAlarms == [tomorrowsFajr])
    }

    @Test
    func silencingTheAdhansLeavesTonesOffAndSunriseAlone() {
        var settings = Settings()
        settings.setSound(.alert, for: .asr)
        settings.notificationSounds[.isha] = .off
        settings.notificationSounds[.sunrise] = .adhan

        let silenced = settings.silencingAdhans()

        #expect([Prayer.fajr, .dhuhr, .maghrib].allSatisfy { silenced.notificationSounds[$0] == .silent })
        #expect([Prayer.fajr, .dhuhr, .maghrib].allSatisfy { silenced.notificationSoundFile(for: $0) == nil })
        #expect(silenced.notificationSounds[.asr] == .alert)
        #expect(silenced.notificationSounds[.isha] == .off)
        #expect(silenced.notificationSounds[.sunrise] == .adhan)
        #expect(silenced.notificationAdhan == settings.notificationAdhan)
    }

    @Test
    func aShuffledAdhanNeedsNoDownload() {
        var settings = Settings()
        Prayer.allCases.forEach { settings.notificationAdhan[$0] = .shuffle }

        let shortAdhans = Set(AdhanSound.shuffleChoices.map { $0.file(for: .short) })
        #expect(settings.notificationSoundFiles.isDisjoint(with: shortAdhans))
    }

    @Test
    func theFullAdhanCountsWhatItPlaysOnlyWhenItIsOn() {
        var settings = Settings()
        settings.notificationAdhan[.fajr] = .makkah
        settings.adhanDuaa = .wasilahFadilah
        #expect(settings.fullAdhanSoundFiles.isEmpty)

        settings.isFullAdhanEnabled = true
        #expect(settings.fullAdhanSoundFiles == ["makkah-fajr.mp3", "al.aqsa.mp3", "wasilah.fadilah.mp3", "takbeer-eid.m4a"])
    }

    @Test
    func aShuffledFullAdhanNeedsNoDownload() {
        var settings = Settings()
        settings.isFullAdhanEnabled = true
        Prayer.allCases.forEach { settings.notificationAdhan[$0] = .shuffle }

        #expect(settings.fullAdhanSoundFiles == ["takbeer-eid.m4a"])
    }

    @Test
    func theIqamaSoundCountsOnlyWithIqamaTimes() {
        var settings = Settings()
        #expect(!settings.notificationSoundFiles.contains("iqama.m4a"))

        settings.iqamaTimes = IqamaTimes(fajr: .minutes(20), dhuhr: nil, asr: nil, maghrib: nil, isha: nil, jumuah: nil)
        #expect(settings.notificationSoundFiles.contains("iqama.m4a"))
    }
}

// MARK: - Reminder sounds without Off

extension SettingsSoundsTests {
    @Test
    func aReminderTimeOfZeroIsTheReminderTurnedOff() {
        var settings = Settings()
        settings.disablePrayerSounds()
        settings.reminderSounds[.dhuhr] = .beep

        #expect(settings.isPrayerSoundsDisabled)

        settings.preAdhanMinutes[.dhuhr] = 10

        #expect(!settings.isPrayerSoundsDisabled)
    }

    /// A device on an earlier version can still save or sync a reminder sound of Off, which plays the prayer's default.
    @Test
    func aReminderSoundOfOffPlaysThePrayersDefault() {
        var settings = Settings()
        settings.disablePrayerSounds()
        settings.preAdhanMinutes[.asr] = 15
        settings.reminderSounds[.asr] = .off
        settings.reminderSounds[.sunrise] = .off

        #expect(!settings.isPrayerSoundsDisabled)
        #expect(settings.reminderSound(for: .asr) == .default)
        #expect(settings.reminderSound(for: .sunrise) == .fajrLong)
    }

    @Test
    func aReminderPlaysTheSoundChosenForIt() {
        var settings = Settings()
        settings.reminderSounds[.dhuhr] = .beep

        #expect(settings.reminderSound(for: .dhuhr) == .beep)
    }

    @Test
    func duhaCountsAsAReminder() {
        var settings = Settings()
        settings.disablePrayerSounds()
        settings.duhaReminder = .minutes(30)

        #expect(!settings.isPrayerSoundsDisabled)
    }

    @Test
    func theDefaultsHaveNoReminderSoundOfOff() {
        #expect(!Prayer.allCases.contains { Settings().reminderSounds[$0] == .off })
        #expect(Settings().reminderSounds[.sunrise] == .fajrLong)
    }
}
