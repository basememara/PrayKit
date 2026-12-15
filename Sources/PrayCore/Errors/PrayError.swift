//
//  PrayError.swift
//  PrayWatch
//
//  Created by Basem Emara on 2019-06-21.
//  Copyright © 2019 Zamzam Inc. All rights reserved.
//

import ZamzamLocation

public enum PrayError: Error {
    case invalidParameters
    /// The day's times are out of order: Fajr after sunrise, or sunrise after Dhuhr.
    case invalidTimes
    /// The day's later times are out of order, which the high-latitude rule decides.
    case invalidElevation
    /// The user's time adjustments put the day's prayers out of order, which the calculation alone keeps in order.
    case invalidAdjustments
    /// A timetable method has no readable table for the day: not published, not downloaded, or past its last year.
    case timetableUnavailable
    case locationDenied
    case locationFailure
    case noInternet
    case compassFailure
    case notificationsDenied
    case backgroundRefreshDenied
    case unknownReason(Error?)
}

public extension PrayError {
    init(_ error: LocationError) {
        switch error {
        case .denied:
            self = .locationDenied
        case .unavailable:
            self = .locationFailure
        }
    }
}
