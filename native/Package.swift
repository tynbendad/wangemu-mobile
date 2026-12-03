// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "wangemu_core",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "wangemu_core", type: .dynamic, targets: ["wangemu_core"]),
    ],
    targets: [
        .target(
            name: "wangemu_core",
            path: ".",
            exclude: [
                "CMakeLists.txt",
                "build",
                "src/Ui.cpp",
                "src/UiCrt.cpp",
                "src/UiCrtConfigDlg.cpp",
                "src/UiCrtErrorDlg.cpp",
                "src/UiCrtFrame.cpp",
                "src/UiCrtStatusBar.cpp",
                "src/UiCrt_Keyboard.cpp",
                "src/UiCrt_Keyboard_martin.cpp",
                "src/UiCrt_Render.cpp",
                "src/UiDiskCtrlCfgDlg.cpp",
                "src/UiDiskFactory.cpp",
                "src/UiMyAboutDlg.cpp",
                "src/UiMyStaticText.cpp",
                "src/UiPrinter.cpp",
                "src/UiPrinterConfigDlg.cpp",
                "src/UiPrinterFrame.cpp",
                "src/UiSystem.cpp",
                "src/UiSystemConfigDlg.cpp",
                "src/UiTermMuxCfgDlg.cpp",
                "src/IoCardXxx.cpp.skeleton",
                "src/IoCardXxx.h.skeleton",
                "src/osx_utils.mm"
            ],
            sources: ["ffi_bridge.cpp", "src"],
            publicHeadersPath: "include",
            cxxSettings: [
                .headerSearchPath("src"),
                .headerSearchPath("wx_shim"),
                .unsafeFlags(["-O2", "-include", "cstring"])
            ]
        )
    ],
    cxxLanguageStandard: .cxx17
)
