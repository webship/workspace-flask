<p align="center"><img src="https://raw.githubusercontent.com/webship/workspace-flask/1.0.x/assets/logo.svg" alt="Flask icon" width="96"></p>

# @webship.co/workspace-flask

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-flask) · [GitHub](https://github.com/webship/workspace-flask) · [Issues](https://github.com/webship/workspace-flask/issues) · [Releases](https://github.com/webship/workspace-flask/releases) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/flask) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Flask for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a Flask app
(the official tutorial app, Flaskr, at a line of Flask, or an app from its repository) and serves it with gunicorn in
a container of its own; the [Flask step pack](https://github.com/webship/flask-steps) wired into the testing setup of
that app; and its AI items — two agents, a skill, a command and two prompts for building and testing Flask apps — each
listed in the workspace folder of its kind.

The app brings its own language in its own container: Python 3.13's official image, pinned by digest, its packages in
a venv of the app's folder (`app/.venv`), made at the first start from the builder's pinned list and kept after.
Nothing of Python or pip runs on the machine.

- **Its server is gunicorn**, the container's main process under an init, so a stop reaches it (Flask's own server is
  for development, and never used).
- **The tutorial app** is fetched from pallets/flask's `examples/tutorial` at the line's tag (3.1.3, the latest, or
  2.3.3 with `--line`), with the line's exact packages (as the step pack's demo pins them), a secret key of the
  project's own (`app/instance/config.py`) and its database made at its first start (`flask init-db`).
- **An app of your own** comes from its repository (`--source`, `--ref`, `--path`), its WSGI app named with `--app`
  (`'myapp:create_app()'`), its packages from its `requirements.txt` (or its own package) and gunicorn.
- **Its SQLite database** (`instance/flaskr.sqlite`, or the file `--db` names) is backed up and restored through the
  plugin's database hook: SQLite's own backup (a consistent copy while the app writes), and a restore checked whole
  first (`PRAGMA integrity_check`).

The workspace is container-based (DDEV by default): an app is a row like any other, so the row menus the core draws
(start, stop, launch, backup, restore, clone, remove, tests) work on it. The builder builds on DDEV by default, and with
`--runtime` on Docker Compose, Podman or a Kubernetes cluster: see [Runtimes](#runtimes). It needs Webship Workspace
1.0.42 or newer, the core with the database hook (webship/workspace#937), and says so on an older one before it makes
anything.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require flask --with-needs     # npm install into the dashboard
bash core/scripts/plugins.sh --activate flask --with-needs    # plugins.flask in settings.yml
bash core/scripts/plugins.sh --install flask                  # the builder, functions, args, AI items
bash core/scripts/plugins.sh --configure flask                # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require flask --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page.

| What | Lands in |
| --- | --- |
| `cmd-flask-project.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `flask-builder`, `flask-tester` | `ai-agents/` |
| The skill `flask-scenarios` | `ai-skills/` |
| The command `/flask-test` | `ai-commands/` |
| The prompts `flask-build-and-test`, `flask-scenarios-for-a-project` | `ai-prompts/` |

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there).
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its items are placed in.

Everything the builder runs for an app runs in the app's own container, through the container tool the workspace
already needs. Making the tutorial app downloads it from GitHub with curl; an app of your own is cloned with git.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-flask-project.sh` | The builder, in the Build list as **Flask (tutorial app)** |
| `scripts/functions/fun-flask.sh` | The bash functions behind it; the names the core's tools look for (`set_flask_users`, `add_flask_users`, `cancel_flask_users`, `testing_configure_flask`) and the database hook (`flask_is_project`, `flask_export_db`, `flask_import_db`, `flask_db_extension`) |
| `scripts/args/arg-flask.sh` | Its argparse; the Build form draws the builder's flags from it |
| `scripts/docker-compose.flask.yaml` | On DDEV, the app's service, copied into the project's `.ddev/` |
| `testing/site.feature` | The first feature the tutorial app gets when testing is set up |
| `ai/` | The agents, the skill, the command and the prompts |
| `src/index.ts` | `register(api)`: what the assistant is told about Flask here |
| `features/flask.feature`, `features/flask-runtimes.feature` | Scenarios for the dashboard's own browser suite |

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Flask (the build makes them with its own tools).

| User | Role in Flask | What they can do |
| --- | --- | --- |
| `tester` | user | Registers and signs in |
| `other` | user | Second account |

Roles as Flask documents them: https://flask.palletsprojects.com/en/stable/tutorial/

## The commands

### Build and serve

```bash
cd ~/workspace/dev
bash cmd-flask-project.sh app1 --install --add-users                       # Flaskr at Flask 3.1.3, its two accounts
bash cmd-flask-project.sh app1 --install --line 2.3.3                      # at Flask 2.3.3
bash cmd-flask-project.sh app1 --install --source https://example.org/app.git --ref main --app 'myapp:create_app()' --db data/app.db
bash cmd-flask-project.sh app1 --install --runtime docker --launch
```

| Flag | What it does |
| --- | --- |
| `--line 3.1.3` / `--line 2.3.3` | The line of Flask of the tutorial app: its exact packages |
| `--source`, `--ref`, `--path` | An app of your own: its repository, its branch or tag, its folder |
| `--app` | Its WSGI app, for gunicorn (needed with `--source`) |
| `--db` | Its SQLite database, a file in the app's folder (`instance/flaskr.sqlite` by default) |
| `--install` | Starts it (its packages in its venv at the first start, its database made) and checks its front page |
| `--add-users` | Registers `webship-tester` and `webship-other` through the tutorial app's own form |
| `--runtime ddev` / `docker` / `podman` / `kubernetes` | The container runtime |
| `--launch` | Opens it in a browser |

### Its database

The row's Backup copies the app's SQLite database with SQLite's own backup, in the app's container, into a `.sqlite`
file beside the archive (a gzipped SQL dump for a `.sql.gz`). The row's Restore checks the file whole first
(`PRAGMA integrity_check`) and puts it in place through the same backup, so a request never reads half of it.

### Test an app

```bash
bash cmd-tools-testing.sh app1          # webship-js, the Flask step pack, the accounts, a first feature
bash cmd-tools-testing.sh app1 --run
```

The testing setup adds `@webship-js/flask-steps` ^2.0.0, its step definitions, the accounts `tester` and `other`
(`FLASK_TESTER_PASSWORD`, `FLASK_OTHER_PASSWORD`, the workspace's by default), the app's address, and for the tutorial
app the one error its pages log (its missing favicon, by its address) and a first feature. A scenario of the tutorial
app reads:

```gherkin
Feature: The blog
  Background:
    Given the web app has the account "tester"

  Scenario: A wrong password, then a post
    When I try to sign in to the web app as "webship-tester" with the password "not-the-password"
    Then the web app should say "Incorrect password."
    Given I am signed in to the web app as "tester"
    When I write the post "Webship test post" saying "Written by the step pack."
    Then the post "Webship test post" should be listed by "tester"
    And the web app's session cookie should be HttpOnly
    When I delete the post "Webship test post"
    Then the post "Webship test post" should not be listed
```

### Runtimes

| Runtime | The address | Proven with this builder |
| --- | --- | --- |
| DDEV (the default) | `https://<name>.ddev.site` | Yes: built in 45 s, the pack 10/10, the first feature 3/3, Backup and Restore |
| Docker Compose (`--runtime docker`) | `http://127.0.0.1:<port>` | Yes: built in 158 s, the pack 10/10, Backup and Restore, stopped in 0.7 s |
| Podman (`--runtime podman`) | `http://127.0.0.1:<port>` | Yes: built in 114 s, the pack 10/10, Backup and Restore, stopped in 1 s |
| Kubernetes (`--runtime kubernetes`) | `http://<node address>:<NodePort>` | Yes (kind): the pack 10/10, Backup and Restore |

Each proof built the tutorial app with `--install --add-users` (on core 1.0.54), ran the step pack's features on
it, and backed it up, changed it and restored it. Lando and Docksal are runtimes of the workspace too, not proven with this builder yet: it says so and stops, before
anything is made.

### Users

| Account | Made by |
| --- | --- |
| `webship-tester`, `webship-other` | `--add-users`, or `cmd-tools-add-users.sh <name> flask`: the tutorial app's own register form, with the workspace's password |

The tutorial app has no way to stop an account from signing in: `cmd-tools-cancel-users.sh <name> flask` says so.

## The AI items

| Item | Kind | What it is for |
| --- | --- | --- |
| `flask-builder` | agent | Builds and fixes Flask apps: the tutorial app or one of your own, its venv, its database's backup and restore |
| `flask-tester` | agent | Writes and runs scenarios with the step pack |
| `flask-scenarios` | skill | The step pack's phrases, the rules that keep a suite green, four example features |
| `/flask-test <app>` | command | Sets the pack up when missing, matches every step, runs, reports |
| `flask-build-and-test` | prompt | Builds an app and proves it |
| `flask-scenarios-for-a-project` | prompt | Writes and runs scenarios for an app's pages and refusals |

Every item says the workspace is container-based (DDEV by default), and the agents and the skill send the reader to
the book *Automated Functional Testing Recipes* first.

## Develop it

```bash
npm install
npm test        # builds, then the unit tests: the manifest, the scripts, the AI items, the needs
npm run lint    # the TypeScript compiler, no output
```

CI runs the same on Node.js 24 and 26, checks that every shell script parses, and runs the plugin's webship-js
features against a dashboard with the plugin installed (`featuresSite`:
`cmd-flask-project.sh ci-flask --install --add-users --runtime docker`).

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## License

ISC (see `LICENSE`).

## Logo

The logo is Simple Icons' Flask icon (`icons/flask.svg` of simple-icons 16.37.0, CC0-1.0), in the colour the set lists
for the brand (`#3BABC3`); its path is unmodified. Flask and its mark are the Pallets project's; this plugin is not
affiliated with or endorsed by it. The logo is not covered by this package's licence.

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.
