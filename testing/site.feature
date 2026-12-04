# A first feature for the demo app of an Express project of the workspace, written by its plugin's testing setup: an
# account signed in and out, Express's own refusal pages with no stack trace, and the session cookie. The step pack
# (@webship-js/express-steps) has more: redirects, the body parsers' refusals, static files, headers.
Feature: The project's Express app
  An account signs in and out; a page the app does not have, and one that fails, are refused without a stack trace.

  Background:
    Given the HTTP app has the account "tester"

  Scenario: Signed in and out, the session cookie HttpOnly
    Given I am signed in to the HTTP app as "tester"
    Then the HTTP app should say "Signed in as webship-tester."
    And the HTTP app's session cookie should be HttpOnly
    When I sign out of the HTTP app
    Then I should not be signed in to the HTTP app

  Scenario: Refusals without a stack trace
    When I go to "/webship-no-such-page"
    Then the HTTP app should answer 404 "Cannot GET /webship-no-such-page"
    When I go to "/boom"
    Then the HTTP app should answer 500 "Internal Server Error"
    And the HTTP app should show no stack trace
