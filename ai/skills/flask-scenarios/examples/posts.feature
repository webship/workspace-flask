# The tutorial app's blog: a post written, edited and deleted by its author, whom alone the app lets edit it. What a
# scenario writes, it deletes.
Feature: Posts of the web app
  An author writes, edits and deletes a post; another account sees it and may not edit it.

  Background:
    Given the web app has the account "tester"
    And the web app has the account "other"

  Scenario: Write, edit and delete a post
    Given I am signed in to the web app as "tester"
    When I write the post "Webship test post" saying "Written by the step pack."
    Then the post "Webship test post" should be listed by "tester"
    And I should be able to edit the post "Webship test post"
    When I edit the post "Webship test post" to "Webship test post, edited"
    Then the post "Webship test post, edited" should be listed
    And the post "Webship test post" should not be listed
    When I delete the post "Webship test post, edited"
    Then the post "Webship test post, edited" should not be listed

  Scenario: Another author's post
    Given I am signed in to the web app as "other"
    When I write the post "Webship other post" saying "Kept by its author."
    Given I am signed in to the web app as "tester"
    Then the post "Webship other post" should be listed by "other"
    And I should not be able to edit the post "Webship other post"
    Given I am signed in to the web app as "other"
    When I delete the post "Webship other post"
    Then the post "Webship other post" should not be listed
