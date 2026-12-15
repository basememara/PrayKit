//
//  AdjustmentOrderTests.swift
//  PrayKitTests
//
//  Created by Basem Emara on 2026-12-15.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation
@testable import PrayCore
import Testing

/// A day the user's own time adjustments put out of order names the adjustments, not the calculation settings.
struct AdjustmentOrderTests {
    private let fixture = PrayTestFixture()

    /// Manama in late November with Isha 75 minutes earlier and Maghrib 15 minutes later, as one user had it:
    /// Isha begins before Maghrib.
    private static let manama = DayFixture(
        "Manama",
        26.2285,
        50.5860,
        "Asia/Bahrain",
        .muslimWorldLeague,
        2026,
        11,
        27,
        adjustments: PrayerAdjustments(
            fajr: 0,
            sunrise: 0,
            dhuhr: -1,
            asr: 0,
            maghrib: 15,
            isha: -75,
            isFajrSunriseRelative: false,
            isIshaMaghribRelative: false,
            elevation: nil
        )
    )

    @Test
    func adjustmentsThatPutIshaBeforeMaghribAreNamedAsTheCause() async throws {
        let request = try Self.manama.request()

        do {
            _ = try await fixture.prayerManager.fetch(for: try Self.manama.firstNoon(), with: request)
            Issue.record("The day was laid out with Isha before Maghrib")
        } catch {
            guard case PrayError.invalidAdjustments = error else {
                Issue.record("Expected invalidAdjustments, got \(error)")
                return
            }
        }
    }

    @Test
    func theSameDayWithoutTheAdjustmentsIsInOrder() async throws {
        let request = try #require(try Self.manama.request().withoutAdjustmentMinutes)
        let day = try await fixture.prayerManager.fetch(for: try Self.manama.firstNoon(), with: request)
        #expect(!day.times.isEmpty)
    }

    @Test
    func aMissingTimetableDayIsNotRetriedWithoutTheAdjustments() async throws {
        let service = MissingDayService()
        let manager = PrayerManager(service: service, log: fixture.log)

        await #expect(throws: PrayError.self) {
            try await manager.fetch(for: try Self.manama.firstNoon(), with: try Self.manama.request())
        }
        #expect(await service.calls == 1)
    }

    @Test
    func aRequestWithNoMinutesHasNothingToRemove() throws {
        let request = try DayFixture("Manama", 26.2285, 50.5860, "Asia/Bahrain", .muslimWorldLeague, 2026, 11, 27).request()
        #expect(request.withoutAdjustmentMinutes == nil)
    }
}

/// A timetable without the day, counting the times it was asked.
private actor MissingDayService: PrayerService {
    private(set) var calls = 0

    func calculate(for date: Date, using calendar: Calendar, with request: PrayerAPI.Request) async throws -> [PrayerTime] {
        calls += 1
        throw PrayError.timetableUnavailable
    }
}
