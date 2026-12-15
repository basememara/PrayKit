// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PrayKit",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "PrayKit", targets: ["PrayKit"]),
        .library(name: "PrayCore", targets: ["PrayCore"]),
        .library(name: "PrayServices", targets: ["PrayServices"]),
        .library(name: "PrayMocks", targets: ["PrayMocks"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/basememara/ZamzamKit.git",
            branch: "main"
        ),
        .package(
            url: "https://github.com/batoulapps/adhan-swift.git",
            branch: "develop"
        )
    ],
    targets: [
        .target(
            name: "PrayKit",
            dependencies: [
                "PrayCore",
                "PrayServices",
                "PrayMocks"
            ],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "PrayKitTests",
            dependencies: [
                "PrayCore",
                "PrayMocks",
                "PrayServices"
            ],
            path: "Tests",
            exclude: ["Authorities", "Snapshots"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "PrayCore",
            dependencies: [
                .product(name: "ZamzamCore", package: "ZamzamKit"),
                .product(name: "ZamzamLocation", package: "ZamzamKit"),
                .product(name: "ZamzamNotification", package: "ZamzamKit"),
                .product(name: "ZamzamUI", package: "ZamzamKit")
            ],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "PrayServices",
            dependencies: [
                "PrayCore",
                .product(name: "Adhan", package: "adhan-swift")
            ],
            resources: [.copy("Resources/PrayerTimetables")],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "PrayMocks",
            dependencies: ["PrayCore"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        )
    ]
)
