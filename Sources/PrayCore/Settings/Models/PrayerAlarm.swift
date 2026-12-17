//
//  PrayerAlarm.swift
//  PrayCore
//
//  Created by Basem Emara on 2026-11-02.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation.NSDate

public struct PrayerAlarm: Codable, Hashable, Sendable {
    public let prayer: Prayer
    public let date: Date

    public init(prayer: Prayer, date: Date) {
        self.prayer = prayer
        self.date = date
    }
}

extension PrayerAlarm {
    /// How far a skip reaches from the alarm it named: past a small move of the alarm, never to another day's.
    static let skipReach: TimeInterval = 6 * 3600

    func isSkip(of alarm: PrayerAlarm) -> Bool {
        prayer == alarm.prayer && abs(date.timeIntervalSince(alarm.date)) < Self.skipReach
    }
}
