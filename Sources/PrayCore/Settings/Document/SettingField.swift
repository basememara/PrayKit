//
//  SettingField.swift
//  PrayCore
//
//  Created by Basem Emara on 2026-10-10.
//  Copyright © 2026 Zamzam Inc. All rights reserved.
//

import Foundation

extension Settings {
    /// The only list of settings: storage, diffing, merging and the wire all walk it.
    static let fields: [any AnySettingField] = [
        SettingField(.calculationMethod, \.calculationMethod, .string),
        SettingField(.juristicMethod, \.juristicMethod, .string),
        SettingField(.fajrDegrees, \.fajrDegrees, .double),
        SettingField(.maghribDegrees, \.maghribDegrees, .double),
        SettingField(.ishaDegrees, \.ishaDegrees, .double),
        SettingField(.elevationRule, optional: \.elevationRule, .string),
        SettingField(.manualMethod, optional: \.manualMethod, .json),
        SettingField(.adjustmentMinutes, optional: \.adjustmentMinutes, .map(.int)),
        SettingField(.adjustmentElevation, optional: \.adjustmentElevation, .string),
        SettingField(.polarResolution, \.polarResolution, .string),
        SettingField(.isGPSEnabled, \.isGPSEnabled, .bool),
        SettingField(.pickedPlace, optional: \.pickedPlace, .json),
        SettingField(.geofenceRadius, \.geofenceRadius, .double, synced: false),
        SettingField(.iqamaTimes, \.iqamaTimes, .json),
        SettingField(.iqamaReminders, \.iqamaReminders, .json),
        SettingField(.isIqamaTimerEnabled, \.isIqamaTimerEnabled, .bool),
        SettingField(.isIqamaHidden, \.isIqamaHidden, .bool),
        SettingField(.enable24hTimeFormat, \.enable24hTimeFormat, .bool),
        SettingField(.hijriDayOffset, \.hijriDayOffset, .int),
        SettingField(.autoIncrementHijri, \.autoIncrementHijri, .bool),
        SettingField(.stopwatchMinutes, \.stopwatchMinutes, .int),
        SettingField(.snoozeMinutes, \.snoozeMinutes, .int),
        SettingField(.preAdhanMinutes, \.preAdhanMinutes, .map(.int)),
        SettingField(.duhaReminder, optional: \.duhaReminder, .json),
        SettingField(.adhanDuaa, \.adhanDuaa, .string),
        SettingField(.notificationAdhan, \.notificationAdhan, .map(.string)),
        SettingField(.notificationSounds, \.notificationSounds, .map(.string)),
        SettingField(.soundsBeforeMute, \.soundsBeforeMute, .map(.string)),
        SettingField(.reminderSounds, \.reminderSounds, .map(.string)),
        SettingField(.duhaSound, \.duhaSound, .string),
        SettingField(.isPlayOnTapEnabled, \.isPlayOnTapEnabled, .bool),
        SettingField(.isPrayerAbbrEnabled, \.isPrayerAbbrEnabled, .bool),
        SettingField(.sunriseAfterIsha, \.sunriseAfterIsha, .bool),
        SettingField(.appearanceMode, \.appearanceMode, .string),
        SettingField(.theme, \.theme, .string),
        SettingField(.prayerActivity, \.prayerActivity, .string, synced: false),
        SettingField(.matchesAppIcon, \.matchesAppIcon, .bool, synced: false),
        SettingField(.isFullAdhanEnabled, \.isFullAdhanEnabled, .bool, synced: false),
        SettingField(.alarms, \.alarms, .json, synced: false),
        SettingField(.isPlacePinned, \.isPlacePinned, .bool, synced: false),
        SettingField(.clearsOneNotification, \.clearsOneNotification, .bool, synced: false),
        SettingField(.skippedAlarm, optional: \.skippedAlarm, .json, synced: false)
    ]
}

// MARK: - Field

/// One setting's knowledge, erased so the table can hold every value type.
protocol AnySettingField: Sendable {
    var key: SettingKey { get }

    /// Whether the setting follows the user to their other devices; the rest describe this device only.
    var isSynced: Bool { get }

    /// Applies a stored value, leaving the default when it doesn't decode.
    func read(_ raw: Any?, into settings: inout Settings)

    /// The value to store, or `nil` to remove the key.
    func raw(of settings: Settings) -> Any?

    /// The value on the wire, or `nil` for no field.
    func wire(of settings: Settings) -> WireValue?

    /// Applies a field from the wire, returning `false` when it can't be used and the setting keeps its value.
    func readWire(_ value: WireValue?, into settings: inout Settings) -> Bool

    /// Whether a missing field is itself a value, as for an optional setting that is off.
    var isOptional: Bool { get }

    func isEqual(_ lhs: Settings, _ rhs: Settings) -> Bool
    func copy(from source: Settings, into target: inout Settings)

    /// A deterministic order between two different values, so two devices that see the same tie pick the same winner.
    func sortsAfter(_ lhs: Settings, _ rhs: Settings) -> Bool
}

struct SettingField<Value: Codable & Equatable & Sendable>: AnySettingField {
    let key: SettingKey
    let isSynced: Bool
    private let keyPath: WritableKeyPath<Settings, Value> & Sendable
    private let decode: @Sendable (Any) -> Value?
    private let encode: @Sendable (Value) -> Any?
    private let decodeWire: @Sendable (WireValue?) -> Value?
    private let encodeWire: @Sendable (Value) -> WireValue?

    init(_ key: SettingKey, _ keyPath: WritableKeyPath<Settings, Value> & Sendable, _ codec: FieldCodec<Value>, synced: Bool = true) {
        self.key = key
        self.isSynced = synced
        self.keyPath = keyPath
        decode = codec.decode
        encode = codec.encode
        decodeWire = { $0.flatMap(codec.decodeWire) }
        encodeWire = codec.encodeWire
    }

    /// An optional setting, where `nil` removes the key and has no field on the wire.
    init<Wrapped>(
        _ key: SettingKey,
        optional keyPath: WritableKeyPath<Settings, Wrapped?> & Sendable,
        _ codec: FieldCodec<Wrapped>,
        synced: Bool = true
    ) where Value == Wrapped? {
        self.key = key
        self.isSynced = synced
        self.keyPath = keyPath
        decode = { codec.decode($0).map { Optional($0) } }
        encode = { $0.flatMap(codec.encode) }
        decodeWire = { field in
            guard let field else { return .some(nil) }
            return codec.decodeWire(field).map { .some($0) }
        }
        encodeWire = { $0.flatMap(codec.encodeWire) }
    }

    func read(_ raw: Any?, into settings: inout Settings) {
        guard let raw, let value = decode(raw) else { return }
        settings[keyPath: keyPath] = value
    }

    func raw(of settings: Settings) -> Any? {
        encode(settings[keyPath: keyPath])
    }

    func wire(of settings: Settings) -> WireValue? {
        encodeWire(settings[keyPath: keyPath])
    }

    func readWire(_ value: WireValue?, into settings: inout Settings) -> Bool {
        guard let decoded = decodeWire(value) else { return false }
        settings[keyPath: keyPath] = decoded
        return true
    }

    var isOptional: Bool {
        decodeWire(nil) != nil
    }

    func isEqual(_ lhs: Settings, _ rhs: Settings) -> Bool {
        lhs[keyPath: keyPath] == rhs[keyPath: keyPath]
    }

    func copy(from source: Settings, into target: inout Settings) {
        target[keyPath: keyPath] = source[keyPath: keyPath]
    }

    func sortsAfter(_ lhs: Settings, _ rhs: Settings) -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys

        let left = (try? encoder.encode([lhs[keyPath: keyPath]])) ?? Data()
        let right = (try? encoder.encode([rhs[keyPath: keyPath]])) ?? Data()
        return right.lexicographicallyPrecedes(left)
    }
}

// MARK: - Codec

/// How a value is stored in a defaults suite and sent over the wire, matching the encodings the defaults
/// suite and the iCloud record have always used.
struct FieldCodec<Value: Sendable>: Sendable {
    let decode: @Sendable (Any) -> Value?
    let encode: @Sendable (Value) -> Any?
    let decodeWire: @Sendable (WireValue) -> Value?
    let encodeWire: @Sendable (Value) -> WireValue?
}

extension FieldCodec where Value == Double {
    static var double: Self {
        Self(
            decode: { $0 as? Double },
            encode: { $0 },
            decodeWire: { wire in
                switch wire {
                case let .double(value):
                    return value
                case let .int(value):
                    return Double(value)
                default:
                    return nil
                }
            },
            encodeWire: { .double($0) }
        )
    }
}

extension FieldCodec where Value == Int {
    static var int: Self {
        Self(
            decode: { $0 as? Int },
            encode: { $0 },
            decodeWire: { wire in
                guard case let .int(value) = wire else { return nil }
                return Int(exactly: value)
            },
            encodeWire: { .int(Int64($0)) }
        )
    }
}

extension FieldCodec where Value == Bool {
    /// A flag, which the iCloud record stores as a number and reads back as "greater than zero".
    static var bool: Self {
        Self(
            decode: { $0 as? Bool },
            encode: { $0 },
            decodeWire: { wire in
                guard case let .int(value) = wire else { return nil }
                return value > 0
            },
            encodeWire: { .int($0 ? 1 : 0) }
        )
    }
}

extension FieldCodec where Value: RawRepresentable, Value.RawValue == String {
    static var string: Self {
        Self(
            decode: { ($0 as? String).flatMap(Value.init(rawValue:)) },
            encode: { $0.rawValue },
            decodeWire: { wire in
                guard case let .string(value) = wire else { return nil }
                return Value(rawValue: value)
            },
            encodeWire: { .string($0.rawValue) }
        )
    }
}

extension FieldCodec where Value: Codable {
    /// A value stored, and sent, as JSON `Data`.
    static var json: Self {
        Self(
            decode: { ($0 as? Data).flatMap { try? JSONDecoder().decode(Value.self, from: $0) } },
            encode: { try? JSONEncoder().encode($0) },
            decodeWire: Self.decodeJSON,
            encodeWire: Self.encodeJSON
        )
    }

    /// A per-prayer map, stored as a dictionary whose entries decode one by one, so an entry this version
    /// doesn't know is dropped rather than losing the map, and sent as JSON `Data`.
    static func map<Element: Sendable>(_ element: FieldCodec<Element>) -> Self
    where Value: RawRepresentable, Value.RawValue == [String: Element] {
        Self(
            decode: { ($0 as? [String: Any]).flatMap { Value(rawValue: $0.compactMapValues(element.decode)) } },
            encode: { $0.rawValue.compactMapValues(element.encode) },
            decodeWire: Self.decodeJSON,
            encodeWire: Self.encodeJSON
        )
    }

    private static func decodeJSON(_ wire: WireValue) -> Value? {
        guard case let .data(data) = wire else { return nil }
        return try? JSONDecoder().decode(Value.self, from: data)
    }

    /// Sorted keys keep a re-save of an unchanged map byte for byte the same.
    private static func encodeJSON(_ value: Value) -> WireValue? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(value)).map { .data($0) }
    }
}
