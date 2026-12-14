// swift-tools-version: 5.9
//
// SPM build: brings PreludeAuth and PreludeAuthSocial from apple-auth-sdk; CocoaPods
// uses the podspec. Keep the version equal to the podspec's (test/native_pins_test.dart).

import PackageDescription

let package = Package(
    name: "prelude_flutter_auth_sdk",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "prelude-flutter-auth-sdk",
            targets: ["prelude_flutter_auth_sdk"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/prelude-so/apple-auth-sdk", exact: "0.10.1"),
        // Same version apple-auth-sdk 0.10.1 resolves. Declared directly
        // so the plugin can call `Prelude` for dispatch and silent
        // verification. Keep equal to the podspec's apple_sdk_version.
        .package(url: "https://github.com/prelude-so/apple-sdk.git", exact: "0.6.1"),
    ],
    targets: [
        .target(
            name: "prelude_flutter_auth_sdk",
            dependencies: [
                .product(name: "PreludeAuth", package: "apple-auth-sdk"),
                .product(name: "PreludeAuthSocial", package: "apple-auth-sdk"),
                .product(name: "Prelude", package: "apple-sdk"),
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
            ]
        ),
    ]
)
