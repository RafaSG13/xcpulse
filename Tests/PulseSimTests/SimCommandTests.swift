import PulseSim
import Testing

@Suite struct SimCommandTests {
    @Test(arguments: [
        (SimCommand.openURL("demo://home"), ["openurl", "booted", "demo://home"]),
        (
            .push(bundleID: "com.a", payloadPath: "/p.json"),
            ["push", "booted", "com.a", "/p.json"]
        ),
        (
            .privacy(.grant, service: "photos", bundleID: "com.a"),
            ["privacy", "booted", "grant", "photos", "com.a"]
        ),
        (
            .privacy(.reset, service: "all", bundleID: nil),
            ["privacy", "booted", "reset", "all"]
        ),
        (
            .statusBarClean,
            [
                "status_bar", "booted", "override", "--time", "9:41", "--dataNetwork", "wifi",
                "--wifiMode", "active", "--wifiBars", "3", "--cellularMode", "active",
                "--cellularBars", "4", "--batteryState", "charged", "--batteryLevel", "100",
            ]
        ),
        (.statusBarReset, ["status_bar", "booted", "clear"]),
        (.setAppearance(.dark), ["ui", "booted", "appearance", "dark"]),
        (.getAppearance, ["ui", "booted", "appearance"]),
        (
            .appDataContainer(bundleID: "com.a"),
            ["get_app_container", "booted", "com.a", "data"]
        ),
        (.screenshot(path: "/s.png"), ["io", "booted", "screenshot", "/s.png"]),
        (
            .recordVideo(path: "/v.mov"),
            ["io", "booted", "recordVideo", "--codec=h264", "--force", "/v.mov"]
        ),
        (
            .location(latitude: 40.4168, longitude: -3.7038),
            ["location", "booted", "set", "40.4168,-3.7038"]
        ),
    ])
    func buildsArguments(command: SimCommand, expected: [String]) {
        #expect(command.arguments(device: "booted") == ["simctl"] + expected)
    }
}
