import Testing

@testable import PulseXcode

@Test(arguments: [
    ("/DD/X-abc/Logs/Build/LogStoreManifest.plist", true),
    ("/DD/X-abc/Build/Products/a.o", false),
    ("/DD/X-abc/Logs/Launch/LogStoreManifest.plist", false),
    ("/DD/X-abc/Logs/Build/ABC.xcactivitylog", false),
    ("/DD/X-abc/Logs/Build/LogStoreManifest.plist.tmp", false),
])
func recognizesTheBuildManifest(path: String, expected: Bool) {
    #expect(DerivedDataScanner.isBuildManifest(path) == expected)
}
