//
//  JakimTimetableTests.swift
//  PrayKitTests
//
//  Created by Basem Emara on 2026-12-15.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation
import PrayCore
import Testing

/// JAKIM against JAKIM's own published timetable, not against what the engine computed before. e-solat computes each
/// zone at a reference point, so a city inside the zone may differ by a minute or two.
struct JakimTimetableTests {
    private let fixture = PrayTestFixture()
    private let prayers: [Prayer] = [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha]

    @Test
    func kualaLumpurStaysWithinThreeMinutesOfESolatAllYear() async throws {
        let timeZone = try #require(TimeZone(identifier: "Asia/Kuala_Lumpur"))
        let calendar = Calendar(identifier: .gregorian, timeZone: timeZone)
        let request = PrayerAPI.Request(coordinates: Coordinates(latitude: 3.1390, longitude: 101.6869), timeZone: timeZone, method: .jakim)

        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Authorities/jakim-wly01-2026.tsv")
        let rows = try String(contentsOf: file, encoding: .utf8)
            .split(separator: "\n")
            .filter { !$0.hasPrefix("#") }
            .dropFirst()
            .map { $0.split(separator: "\t").map(String.init) }

        var misses: [String] = []

        for row in rows {
            let ymd = row[0].split(separator: "-").compactMap { Int($0) }
            let noon = try #require(calendar.date(from: DateComponents(year: ymd[0], month: ymd[1], day: ymd[2], hour: 12)))
            let day = try await fixture.prayerManager.fetch(for: noon, with: request)

            for (prayer, official) in zip(prayers, row.dropFirst()) {
                let hm = official.split(separator: ":").compactMap { Int($0) }
                let published = try #require(calendar.date(bySettingHour: hm[0], minute: hm[1], second: 0, of: noon))
                let computed = try #require(day.times[prayer]).dateInterval.start
                let minutes = Int((computed.timeIntervalSince(published) / 60).rounded())

                if abs(minutes) > 3 {
                    misses.append("\(row[0]) \(prayer.rawValue): \(official) published, \(minutes) min off")
                }
            }
        }

        let missed = misses.count
        #expect(rows.count == 365)
        #expect(missed == 0, "Off e-solat by more than 3 minutes:\n\(misses.prefix(20).joined(separator: "\n"))")
    }
}
