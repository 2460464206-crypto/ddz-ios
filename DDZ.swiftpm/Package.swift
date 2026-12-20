// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "DDZ",
    platforms: [.iOS("16.0")],
    products: [
        .iOSApplication(name: "斗地主智囊", targets: ["AppModule"],
            bundleIdentifier: "com.ddz.assistant.ios", displayVersion: "0.1", bundleVersion: "1",
            appIcon: .placeholder(icon: .star), accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [.phone, .pad],
            supportedInterfaceOrientations: [.portrait, .landscapeLeft, .landscapeRight, .portraitUpsideDown(.when(deviceFamilies: [.pad]))])
    ],
    targets: [.executableTarget(name: "AppModule", path: ".")]
)
