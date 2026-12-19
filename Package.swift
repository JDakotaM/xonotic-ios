// swift-tools-version:5.9
import PackageDescription

let package = Package(
  name: "Xonotic",
  platforms: [.iOS(.v15)],
  products: [
    .executable(name: "Xonotic", targets: ["Xonotic"])
  ],
  targets: [
    // SDL2, libjpeg-turbo, libpng, FreeType, Ogg and Vorbis. Built by scripts/build-deps.sh
    .binaryTarget(name: "XonoticDeps", path: "Vendor/XonoticDeps.xcframework"),
    .target(
      name: "DarkPlaces",
      dependencies: ["XonoticDeps"],
      exclude: ["dpdefs"],
      cSettings: [
        .headerSearchPath("."),
        .headerSearchPath("../../Vendor/include"),
        .define("CONFIG_MENU"),
        .define("GLES_SILENCE_DEPRECATION"),
        .define("_FILE_OFFSET_BITS", to: "64"),
        // Same optimization as upstream, also in debug builds: the game is unplayable at -O0
        .unsafeFlags(["-O3", "-fno-math-errno", "-fno-trapping-math", "-w"]),
      ]
    ),
    .executableTarget(
      name: "Xonotic",
      dependencies: ["DarkPlaces", "XonoticDeps"],
      resources: [.copy("GameData")],
      cSettings: [.headerSearchPath("../../Vendor/include")],
      linkerSettings: [
        .linkedLibrary("z"),
        .linkedLibrary("iconv"),
        .linkedFramework("AVFoundation"),
        .linkedFramework("AudioToolbox"),
        .linkedFramework("CoreAudio"),
        .linkedFramework("CoreBluetooth"),
        .linkedFramework("CoreGraphics"),
        .linkedFramework("CoreHaptics"),
        .linkedFramework("CoreMotion"),
        .linkedFramework("CoreVideo"),
        .linkedFramework("Foundation"),
        .linkedFramework("GameController"),
        .linkedFramework("Metal"),
        .linkedFramework("OpenGLES"),
        .linkedFramework("QuartzCore"),
        .linkedFramework("UIKit"),
      ]
    ),
  ],
  cLanguageStandard: .gnu17
)
