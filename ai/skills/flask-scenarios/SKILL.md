---
name: flask-scenarios
description: The phrases of the Flask step pack (@webship-js/flask-steps) for webship-js scenarios of a Flask app built in the container-based Webship Workspace (DDEV by default) with cmd-flask-project.sh — accounts registered and signed in and out through the app's forms, its flash messages, posts written, edited and deleted, Werkzeug's refusal pages, the session cookie and JSON answers. Use when writing or fixing a feature for such an app, or when a step about a Flask app does not match.
---

# Scenarios for a Flask app

A Flask app answers each form with a new page (a redirect, or the same form again with a flash message), refuses with
Werkzeug's own pages, and keeps who is signed in in a session cookie. The pack's steps do what a person does on its
pages and wait for the page that answers each form, never for a fixed time. Its phrases say "the web app", never the
framework's name. The workspace is container-based (DDEV by default). The pack's own features on the tutorial app are its
examples: `examples/posts.feature` (a post
written, edited and deleted, another author's), `examples/refusals.feature` (Werkzeug's pages),
`examples/session.feature` (the session cookie) and `examples/json.feature` (JSON answers).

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
- **For Flask.** Start with `ch10-authentication-authorization.md` (signing in, who may do what, and a refusal),
  `ch11-api-testing-recipes.md` (its JSON answers) and `ch44-javascript-and-friendly-errors.md` (the browser's errors,
  and the ones let through).

## Keeping a suite green

Rules that keep a suite green twice in a row:

- An account a scenario needs is made with `Given the web app has the account "…"`, which counts a name already taken
  as there: never a plain register in a Background.
- What a scenario writes, it deletes in the same scenario.
- A page a scenario loads with a 4xx on purpose logs it in the console: let it through in cucumber.js, by its status
  and address, and check the refusal with the pack's step.
- Passwords never go in a feature: the accounts' come from the environment (worldParameters.users).

## The phrases

20 step definitions; each has five examples in its JSDoc block.

### `flask-accounts.steps.js` (7)

- `Given the web app has the account "<account>"`: registered through the form when it is not there yet; a name
  taken counts as there.
- `When I register on the web app as "<account>"`
- `Given I am signed in to the web app as "<account>"`: the session's cookies cleared first.
- `When I try to sign in to the web app as "<user name>" with the password "<password>"`: a refusal to see.
- `When I sign out of the web app`
- `Then the web app should say "<message>"`: the flash message, as a whole.
- `Then I should be signed in to the web app as "<account>"` / `Then I should not be signed in to the web app`

### `flask-posts.steps.js` (5)

- `When I write the post "<title>" saying "<body>"`
- `When I edit the post "<title>" to "<new title>"`
- `When I delete the post "<title>"`: its confirm accepted.
- `Then the post "<title>" should be listed` (`by "<account>"`) / `should not be listed`
- `Then I should be able to edit the post "<title>"` / `should not be able to edit`

### `flask-errors.steps.js` (4)

- `Then the web app should answer <status> "<reason>"`: the HTTP status of the page loaded last, its title
  "<status> <reason>" and its h1.
- `Then the web app should explain "<text>"`
- `Then the web app should send me to its sign-in form`
- `Then the web app should show no debugger`

### `flask-session.steps.js` (2)

- `Then the web app's session cookie should be HttpOnly` / `Secure` (or `should not be`)
- `Then the web app's session cookie should have SameSite "<Lax|Strict|None>"` / `should have no SameSite`

### `flask-json.steps.js` (2)

- `Then the web app should have answered <status> with the error "<text>"`
- `Then the web app's answer should list <n> "<property>"`

