//
//  PrayerAPI.swift
//  PrayCore
//
//  Created by Basem Emara on 2019-06-11.
//  Copyright © 2019 Zamzam Inc. All rights reserved.
//

import Foundation.NSDate
import Foundation.NSDateInterval
import Foundation.NSTimeZone

public protocol PrayerService: Sendable {
    func calculate(for date: Date, using calendar: Calendar, with request: PrayerAPI.Request) async throws -> [PrayerTime]
}

// MARK: - Namespace

public enum PrayerAPI {}

public extension PrayerAPI {
    struct Request: Equatable, Codable, Sendable {
        public let coordinates: Coordinates
        public let timeZone: TimeZone
        public let method: CalculationMethod
        public let jurisprudence: Madhab
        public let elevation: ElevationRule?
        public let fajrDegrees: Double?
        public let maghribDegrees: Double?
        public let ishaDegrees: Double?
        public let adjustments: PrayerAdjustments?
        public let polarResolution: PolarResolution
        public let filter: PrayerFilter

        public init(
            coordinates: Coordinates,
            timeZone: TimeZone,
            method: CalculationMethod,
            jurisprudence: Madhab = .standard,
            elevation: ElevationRule? = nil,
            fajrDegrees: Double? = nil,
            maghribDegrees: Double? = nil,
            ishaDegrees: Double? = nil,
            adjustments: PrayerAdjustments? = nil,
            polarResolution: PolarResolution = .nearestLatitude,
            filter: PrayerFilter = .all
        ) {
            self.coordinates = coordinates
            self.timeZone = timeZone
            self.method = method
            self.jurisprudence = jurisprudence
            self.elevation = elevation
            self.fajrDegrees = fajrDegrees
            self.maghribDegrees = maghribDegrees
            self.ishaDegrees = ishaDegrees
            self.adjustments = adjustments
            self.polarResolution = polarResolution
            self.filter = filter
        }

        /// The request for the place, or `nil` before the device has one.
        public init?(
            settings: Settings,
            place: Place?,
            timeZone: TimeZone? = nil,
            method: CalculationMethod? = nil,
            filter: PrayerFilter = .all
        ) {
            guard let place else { return nil }

            self.init(
                coordinates: place.coordinates,
                timeZone: timeZone ?? place.timeZone,
                method: method ?? settings.method(at: place),
                jurisprudence: settings.juristicMethod,
                elevation: settings.elevationRule,
                fajrDegrees: settings.fajrDegrees,
                maghribDegrees: settings.maghribDegrees,
                ishaDegrees: settings.ishaDegrees,
                adjustments: PrayerAdjustments(
                    adjustmentMinutes: settings.adjustmentMinutes,
                    adjustmentElevation: settings.adjustmentElevation
                ),
                polarResolution: settings.polarResolution,
                filter: filter
            )
        }

        /// The same request with every time adjustment at zero, its other choices kept, or `nil` when it moves no time.
        public var withoutAdjustmentMinutes: Self? {
            guard let adjustments, [adjustments.fajr, adjustments.sunrise, adjustments.dhuhr, adjustments.asr, adjustments.maghrib, adjustments.isha].contains(where: { $0 != 0 })
            else { return nil }

            return Self(
                coordinates: coordinates,
                timeZone: timeZone,
                method: method,
                jurisprudence: jurisprudence,
                elevation: elevation,
                fajrDegrees: fajrDegrees,
                maghribDegrees: maghribDegrees,
                ishaDegrees: ishaDegrees,
                adjustments: PrayerAdjustments(
                    fajr: 0,
                    sunrise: 0,
                    dhuhr: 0,
                    asr: 0,
                    maghrib: 0,
                    isha: 0,
                    isFajrSunriseRelative: adjustments.isFajrSunriseRelative,
                    isIshaMaghribRelative: adjustments.isIshaMaghribRelative,
                    elevation: adjustments.elevation
                ),
                polarResolution: polarResolution,
                filter: filter
            )
        }
    }
}
