import XCTest

/// Signs in with the reviewer account (CI secrets REVIEWER_EMAIL / REVIEWER_PASSWORD, passed as
/// TEST_RUNNER_ env vars), walks first-launch onboarding, opens Profile and checks it finishes loading.
final class ProfileUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func testProfileLoadsAfterSignIn() throws {
        let env = ProcessInfo.processInfo.environment
        guard let email = env["REVIEWER_EMAIL"], let password = env["REVIEWER_PASSWORD"], !email.isEmpty, !password.isEmpty else {
            throw XCTSkip("Reviewer credentials are not configured")
        }
        let app = XCUIApplication()
        app.launchArguments += ["-UITestSkipAppLock"]
        app.launch()

        let emailEntry = app.buttons["Continue with email"]
        if emailEntry.waitForExistence(timeout: 30) {
            emailEntry.tap()
            let emailField = app.textFields["Email address"]
            XCTAssertTrue(emailField.waitForExistence(timeout: 10))
            emailField.tap(); emailField.typeText(email)
            let passwordField = app.secureTextFields.firstMatch
            passwordField.tap(); passwordField.typeText(password)
            app.buttons["Sign in"].firstMatch.tap()
        }

        // First-launch onboarding: skip every permission and the username step.
        for _ in 0..<6 {
            if app.buttons["Skip for now"].waitForExistence(timeout: 3) { app.buttons["Skip for now"].tap(); break }
            if app.buttons["Skip"].exists { app.buttons["Skip"].tap() }
        }
        addUIInterruptionMonitor(withDescription: "System alerts") { alert in
            alert.buttons.element(boundBy: 0).tap(); return true
        }

        let profile = app.tabBars.buttons["Profile"]
        XCTAssertTrue(profile.waitForExistence(timeout: 45), "Did not reach the main tabs after sign-in")
        profile.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Username"].firstMatch.waitForExistence(timeout: 10))

        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Profile"; shot.lifetime = .keepAlways
        add(shot)
    }
}
