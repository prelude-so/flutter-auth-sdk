// swift-tools-version: 5.9
//
// Used by Xcode in SPM mode; the production build is CocoaPods
// (`prelude_flutter_auth_sdk.podspec`), which brings in PreludeAuth.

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
    targets: [
        .target(
            name: "prelude_flutter_auth_sdk",
            resources: [
                .process("PrivacyInfo.xcprivacy"),
            ]
        ),
    ]
)
