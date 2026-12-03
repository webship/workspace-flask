# Werkzeug's own pages of a refusal, the same words on both lines, and the sign-in form a page that needs an account
# sends to. Each scenario loads its refusal on purpose (cucumber.js lets those through by their address).
Feature: Refusals of the web app
  A page the app does not have, a post that is not there, a delete opened as a page and a page that needs an account
  are each refused, and no refusal shows the debugger.

  Scenario: A page the web app does not have
    When I go to "/webship-no-such-page"
    Then the web app should answer 404 "Not Found"
    And the web app should explain "The requested URL was not found on the server."
    And the web app should show no debugger

  Scenario: A post that is not there
    Given the web app has the account "tester"
    And I am signed in to the web app as "tester"
    When I go to "/999/update"
    Then the web app should answer 404 "Not Found"
    And the web app should explain "Post id 999 doesn't exist."

  Scenario: A post's delete opened as a page
    When I go to "/1/delete"
    Then the web app should answer 405 "Method Not Allowed"
    And the web app should explain "The method is not allowed for the requested URL."
    And the web app should show no debugger

  Scenario: A page that needs an account
    When I go to "/create"
    Then the web app should send me to its sign-in form
