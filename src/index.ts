/**
 * Flask for Webship Workspace: a plugin for Flask apps.
 *
 * What the package carries is placed by the installer from the manifest: the builder in the sites folders, its
 * functions, argparse and machine files (the project's compose service on DDEV, a first feature) under
 * core/scripts/plugins/flask/, its AI items (ai/) in the AI folders. The builder makes a Flask app (the official
 * tutorial app, Flaskr, at a line of Flask, or an app from its repository) and serves it with gunicorn in Python's own
 * image, its packages in a venv of the app's folder; its SQLite database is the plugin's to back up and restore (the
 * core's database hook: SQLite's own backup, checked). The step pack (@webship-js/flask-steps) goes into the testing
 * setup of such an app with the core's `cmd-tools-testing.sh <project>`. What register() adds is what the assistant
 * is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name, which its functions are named after. */
export const PLATFORM = 'flask';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-flask-project.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['flask-builder', 'flask-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['flask-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['flask-test'];

/** The prompts the installer places in the AI Prompts folder: whole launch commands for a new session. */
export const PROMPTS = ['flask-build-and-test', 'flask-scenarios-for-a-project'];

/** What the assistant is told about Flask in this workspace. */
export function assistantContext(): string {
  return [
    'Flask (a plugin, @webship.co/workspace-flask): its builder makes a Flask app and serves it with gunicorn in Python 3.13\'s own image,',
    'with `bash cmd-flask-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos), at https://<name>.ddev.site:',
    'the official tutorial app (Flaskr, a small blog with accounts) at Flask 3.1.3, or `--line 2.3.3`, or an app of your own with --source,',
    '--ref, --path and --app (its WSGI app). Its packages are in a venv of the app\'s folder, made at the first start; Python runs in the app\'s',
    'container, never on the machine. Its SQLite database (instance/flaskr.sqlite, or --db) is backed up and restored through the row\'s Backup',
    'and Restore (the core\'s database hook: SQLite\'s own backup, checked with PRAGMA integrity_check). --add-users registers webship-tester and',
    'webship-other through the app\'s own form. `--runtime docker`, `podman` or `kubernetes` builds it on Docker Compose, Podman or a Kubernetes',
    'cluster instead. `bash cmd-tools-testing.sh <name>` sets up webship-js with the step pack @webship-js/flask-steps on such an app: its steps',
    'sign in through the app\'s forms, read its flash messages and Werkzeug\'s refusal pages, write and delete posts, check the session cookie and',
    'read JSON answers, waiting on the page that answers each form.',
    `For building or fixing a Flask app, hand over to the agent \`${AGENTS[0]}\`; for testing one, to \`${AGENTS[1]}\`.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <project>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run python, pip or npm on the host for a project.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
