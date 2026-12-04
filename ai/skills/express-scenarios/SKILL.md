---
name: express-scenarios
description: The phrases of the Express step pack (@webship-js/express-steps) for webship-js scenarios of an Express app built in the container-based Webship Workspace (DDEV by default) with cmd-express-project.sh — accounts registered and signed in and out through the app's forms, its flash messages, Express's own refusal pages with no stack trace, redirects, the body parsers' and content negotiation's refusals, static files' caching and 304, headers and the session cookie. Use when writing or fixing a feature for such an app, or when a step about an Express app does not match.
---

# Scenarios for an Express app

An Express app answers each form with a redirect to a new page, refuses with Express's own pages (titled "Error", the
status's text in a `<pre>`), serves its files through express.static, and keeps who is signed in in a session cookie.
The pack's steps do what a person does on its pages and wait for the page that answers each form, never for a fixed
time. Its phrases say "the HTTP app", never the framework's name. The workspace is container-based (DDEV by default).
The pack's own features on its demo app are its examples: `examples/accounts.feature` (signing in and out, a wrong
password, a page that needs an account), `examples/answers.feature` (Express's own answers), `examples/static.feature`
(static files and headers) and `examples/session.feature` (the session cookie).

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Express.** Start with `ch10-authentication-authorization.md` (signing in, a refusal),
  `ch11-api-testing-recipes.md` (its JSON answers and refusals) and `ch44-javascript-and-friendly-errors.md` (the
  browser's errors, and the ones let through).

## Keeping a suite green

- An account a scenario needs is made with `Given the HTTP app has the account "…"`, which counts a name already taken
  as there: never a plain register in a Background.
- A page a scenario loads with a 4xx or 5xx on purpose logs it in the console: let it through in cucumber.js, by its
  status and address, and check the refusal with the pack's step.
- Passwords never go in a feature: the accounts' come from the environment (worldParameters.users).
- The demo keeps its accounts in memory: a restart forgets them, and the Background registers them again.

## The phrases

18 step definitions; each has five examples in its JSDoc block.

### `express-accounts.steps.js` (6)

- `Given the HTTP app has the account "<account>"`: registered through the form when it is not there yet; a name
  taken counts as there.
- `Given I am signed in to the HTTP app as "<account>"`: the session's cookies cleared first.
- `When I try to sign in to the HTTP app as "<account>" with a wrong password`: a wrong password made by the step.
- `When I sign out of the HTTP app`
- `Then the HTTP app should say "<message>"`: the flash message, as a whole.
- `Then I should be signed in to the HTTP app as "<account>"` / `Then I should not be signed in to the HTTP app`

### `express-answers.steps.js` (7)

- `Then the HTTP app should answer <status> "<text>"`: the status and the text of Express's own page, of the request
  this pack sent last in the scenario, or else of the page loaded last.
- `Then the HTTP app should show no stack trace`
- `Then the HTTP app should redirect "<path>" to "<path>"`: a 3xx and its Location, not followed.
- `When I send the HTTP app the JSON "<raw>" at "<path>"` / `When I send the HTTP app a JSON body of <n> bytes at "<path>"`
- `When I ask the HTTP app for "<path>" as "<type>"`: its Accept.
- `Then the HTTP app should send the header "<name>"` (`with "<value>"`) / `should not send the header "<name>"`

### `express-static.steps.js` (3)

- `Then the HTTP app should cache "<path>" for <n> seconds`
- `Then the HTTP app should answer "<path>" again with 304`: asked again with its ETag.
- `Then the HTTP app should not serve "<path>"`: 404.

### `express-session.steps.js` (2)

- `Then the HTTP app's session cookie should be HttpOnly` / `Secure` (or `should not be`)
- `Then the HTTP app's session cookie should have SameSite "<Lax|Strict|None>"` / `should have no SameSite`
