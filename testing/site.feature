# A first feature for the tutorial app (Flaskr) of a Flask project of the workspace, written by its plugin's testing
# setup: an account signed in and out, a post written and deleted, and a refusal. The step pack
# (@webship-js/flask-steps) has more: the flash messages, another author's post, the session cookie, JSON answers.
Feature: The project's Flask app
  An account signs in, writes a post and deletes it, and a page the app does not have is refused.

  Background:
    Given the web app has the account "tester"

  Scenario: Signed in, a post written and deleted, signed out
    Given I am signed in to the web app as "tester"
    When I write the post "Webship first feature" saying "Written by the testing setup."
    Then the post "Webship first feature" should be listed by "tester"
    When I delete the post "Webship first feature"
    Then the post "Webship first feature" should not be listed
    When I sign out of the web app
    Then I should not be signed in to the web app

  Scenario: A page the web app does not have
    When I go to "/webship-no-such-page"
    Then the web app should answer 404 "Not Found"
    And the web app should show no debugger
