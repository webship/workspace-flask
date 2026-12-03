# The demo's JSON answers (its own blueprint, under /api), sent by webship-js's API steps.
Feature: JSON answers of the web app
  The app answers in JSON with its own refusals, and lists what it keeps.

  Background:
    Given the API base URL is "/"

  Scenario: A post that is not there
    When I send a GET request to "/api/posts/999"
    Then the web app should have answered 404 with the error "Post 999 not found."

  Scenario: Writing without an account
    When I send a POST request to "/api/posts" with body:
      """
      { "title": "Webship test post", "body": "Refused." }
      """
    Then the web app should have answered 401 with the error "Sign in first."

  Scenario: The posts, none left by the other scenarios
    When I send a GET request to "/api/posts"
    Then the API response code should be 200
    And the web app's answer should list 0 "posts"
