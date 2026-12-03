# The session cookie as the app sets it when it signs an account in (Flask's defaults: HttpOnly, no SameSite, not
# Secure over HTTP).
Feature: The session cookie of the web app
  The session cookie is kept out of the page's scripts' reach, and its other flags are as the app's config says.

  Scenario: The session cookie's flags
    Given the web app has the account "tester"
    And I am signed in to the web app as "tester"
    Then the web app's session cookie should be HttpOnly
    And the web app's session cookie should not be Secure
    And the web app's session cookie should have no SameSite
