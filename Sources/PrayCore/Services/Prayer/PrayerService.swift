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
        public private(set) var adjustments: PrayerAdjustments?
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

        /// The same request with the user's time adjustments removed, as Reset leaves them, or `nil` when it has none.
        var withoutAdjustmentMinutes: Self? {
            guard let adjustments else { return nil }

            let unadjusted = PrayerAdjustments(adjustmentMinutes: nil, adjustmentElevation: adjustments.elevation)
            guard adjustments != unadjusted else { return nil }

            var request = self
            request.adjustments = unadjusted
            return request
        }
    }
}
