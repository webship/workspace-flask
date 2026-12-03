import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-flask.sh');
const STAND_INS = path.join(PKG, 'tests', 'fixtures', 'stand-ins.sh');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const tmp = (name: string) => fs.mkdtempSync(path.join(os.tmpdir(), `flask-${name}-`));
const PYTHON = 'docker.io/library/python@sha256:168d3a5d10f2152f8e8d77b6843ac82c22a846cfefeef7afdf9aa630404e82a7';

// The cucumber.js webship-js 2.0.19 scaffolds (bin/init-webship.js), as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    timeout: 30000,
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
      selectors: {
        css: {},
      },
    },
  },
};
`;

/** Run bash with the stand-ins and the plugin's functions sourced; every call of a stand-in is written to LOG. */
function bash(script: string, env: Record<string, string> = {}) {
  const dir = tmp('run');
  const log = path.join(dir, 'calls.log');
  const r = spawnSync('bash', ['-c', `source ${STAND_INS}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', cwd: env.CWD || dir, env: { ...process.env, LOG: log, ...env } });
  const calls = fs.existsSync(log) ? fs.readFileSync(log, 'utf8') : '';
  return { status: r.status, stdout: r.stdout, stderr: r.stderr, calls, dir };
}

/** A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. */
function project(kind: 'tutorial' | 'own' | 'drupal', scaffold = SCAFFOLD) {
  const root = tmp('plugin');
  const dir = path.join(root, 'dev', 'app1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: app1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind !== 'drupal') {
    fs.writeFileSync(path.join(dir, '.ddev', 'config.flask.yaml'), '# A Flask app in this project.\n');
    fs.mkdirSync(path.join(dir, '.webship-flask'));
    fs.writeFileSync(path.join(dir, '.webship-flask', 'wsgi'), kind === 'tutorial' ? 'flaskr:create_app()\n' : 'myapp:app\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), scaffold);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'app1', devDependencies: { 'webship-js': '^2.0.20' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'flask'), { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing', 'site.feature'), path.join(scripts, 'plugins', 'flask', 'site.feature'));
  fs.copyFileSync(path.join(PKG, 'scripts', 'docker-compose.flask.yaml'), path.join(scripts, 'plugins', 'flask', 'docker-compose.flask.yaml'));
  return { root, dir, scripts };
}

function loadConfig(file: string, env: Record<string, string> = {}) {
  const r = spawnSync(process.execPath, ['-e', 'process.stdout.write(JSON.stringify(require(process.argv[1])))', file], { encoding: 'utf8', env: { ...process.env, ...env } });
  assert.strictEqual(r.status, 0, r.stderr);
  return JSON.parse(r.stdout);
}

test('the default accounts: two, registered through the app\'s own form, with the workspace\'s password', () => {
  const r = bash('set_flask_users ; echo "${users[*]}|${user_tester_name}|${user_other_name}"');
  assert.strictEqual(r.stdout.trim(), 'tester other|webship-tester|webship-other');
});

test('the testing hook adds the step pack, the accounts, the favicon\'s 404 by its address, the address and a first feature, once', () => {
  const { dir, scripts } = project('tutorial');
  const r = bash(`testing_configure_flask ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.strictEqual(JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8')).devDependencies['@webship-js/flask-steps'], '^2.0.0');
  const config = loadConfig(path.join(dir, 'cucumber.js')).default;
  assert.ok(config.require.includes('node_modules/@webship-js/flask-steps/tests/step-definitions/*.js'));
  assert.deepStrictEqual(Object.keys(config.worldParameters.users), ['tester', 'other']);
  assert.strictEqual(config.worldParameters.launchUrl, 'https://app1.ddev.site');
  const re = new RegExp(config.worldParameters.javascript.ignore);
  assert.ok(re.test('Failed to load resource: the server responded with a status of 404 (NOT FOUND) @ https://app1.ddev.site/favicon.ico'));
  assert.ok(re.test('Failed to load resource: the server responded with a status of 404 (NOT FOUND) @ https://app1.ddev.site/webship-no-such-page'));
  assert.ok(!re.test('Failed to load resource: the server responded with a status of 404 (NOT FOUND) @ https://app1.ddev.site/other.ico'));
  assert.ok(fs.existsSync(path.join(dir, 'tests', 'features', 'site.feature')));
  const again = bash(`testing_configure_flask ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.doesNotMatch(again.stdout, /cucumber\.js:|package\.json:|site\.feature/, 'a second run adds nothing');
});

test('an app of your own gets the step pack and the accounts, no first feature and no allowed error', () => {
  const { dir, scripts } = project('own');
  const r = bash(`testing_configure_flask ${dir}`, { WORKSPACE_SCRIPTS: scripts, PROJECT_NAME: 'app1' });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.ok(!fs.existsSync(path.join(dir, 'tests', 'features', 'site.feature')));
  assert.doesNotMatch(fs.readFileSync(path.join(dir, 'cucumber.js'), 'utf8'), /favicon/);
});

test('the testing hook waits for the testing stack, and leaves any other project alone', () => {
  const { dir, scripts } = project('drupal');
  const r = bash(`testing_configure_flask ${dir}`, { WORKSPACE_SCRIPTS: scripts });
  assert.strictEqual(r.status, 0);
  assert.strictEqual(r.stdout, '');
});

test('a new tutorial app on DDEV: Flaskr at its line, the exact packages, a secret key of its own, Python by digest, started and checked, its accounts registered', () => {
  const { root, scripts } = project('drupal');
  const r = bash('flask_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app2', INSTALL: 'yes', ADD_USERS: 'yes', LINE: '2.3.3' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
  const dir = path.join(root, 'dev', 'app2');
  assert.match(r.calls, /curl -fsSL https:\/\/github\.com\/pallets\/flask\/archive\/refs\/tags\/2\.3\.3\.tar\.gz/);
  const req = fs.readFileSync(path.join(dir, '.webship-flask', 'requirements.txt'), 'utf8');
  assert.match(req, /^Flask==2\.3\.3$/m); assert.match(req, /^Werkzeug==2\.3\.8$/m); assert.match(req, /^gunicorn==23\.0\.0$/m); assert.match(req, /^\.$/m);
  assert.strictEqual(fs.readFileSync(path.join(dir, '.webship-flask', 'wsgi'), 'utf8').trim(), 'flaskr:create_app()');
  assert.match(fs.readFileSync(path.join(dir, 'app', 'instance', 'config.py'), 'utf8'), /^SECRET_KEY = '[0-9a-f]{64}'$/m);
  assert.strictEqual(fs.statSync(path.join(dir, '.webship-flask')).mode & 0o777, 0o700);
  assert.strictEqual(fs.readFileSync(path.join(dir, '.ddev', '.env'), 'utf8'), `FLASK_PYTHON_IMAGE=${PYTHON}\n`);
  assert.match(r.calls, /ddev config --project-type=generic --webserver-type=generic --docroot= --project-name=app2 --omit-containers=db --auto/);
  assert.match(r.calls, /ddev start -y/);
  assert.match(r.stdout, /webship-tester[\s\S]*made\./);
});

test('an app of your own: its repository, --app required, its requirements.txt and gunicorn', () => {
  const { root, scripts } = project('drupal');
  let r = bash('flask_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app3', SOURCE: 'https://example.org/app.git' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stdout, /--app/);
  r = bash('flask_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app3', SOURCE: 'https://example.org/app.git', WSGI_APP: 'myapp:app', DB_FILE: 'data/app.db' });
  assert.strictEqual(r.status, 0, r.stdout + r.stderr);
  const own = path.join(root, 'dev', 'app3', '.webship-flask');
  assert.strictEqual(fs.readFileSync(path.join(own, 'requirements.txt'), 'utf8'), '-r /var/www/html/app/requirements.txt\ngunicorn==23.0.0\n');
  assert.strictEqual(fs.readFileSync(path.join(own, 'db'), 'utf8').trim(), 'data/app.db');
});

test('an unproven line, a bad name, a path out of the app or an unproven runtime stop the build before anything is made', () => {
  const { root, scripts } = project('drupal');
  for (const env of [{ LINE: '1.1.4' }, { PROJECT_NAME: 'Bad_Name' }, { DB_FILE: '../x.db' }] as Record<string, string>[]) {
    const r = bash('flask_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app4', ...env });
    assert.strictEqual(r.status, 1, JSON.stringify(env));
    assert.doesNotMatch(r.calls, /drop_database|ddev config/);
  }
  const r = bash('runtime_of() { echo lando ; } ; flask_build', { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app4' });
  assert.match(r.stdout, /not proven for it yet/);
});

for (const rt of ['docker', 'podman']) {
  test(`on ${rt}: Python's image as the stack, the app's server from its venv; never a ddev.site`, () => {
    const { root, scripts } = project('drupal');
    const stubs = `runtime_of() { echo ${rt} ; } ; rt_url() { echo http://127.0.0.1:8600 ; } ; rt_claim() { echo "rt_claim $*" >> "$LOG" ; } ; rt_stack() { echo "rt_stack $*" >> "$LOG" ; } ; rt_serve() { echo "rt_serve $*" >> "$LOG" ; } ;`;
    const r = bash(`${stubs} flask_build`, { WORKSPACE_SCRIPTS: scripts, WORKSPACE_ROOT: root, doc_name: 'dev', PROJECT_NAME: 'app5' });
    assert.strictEqual(r.status, 0, r.stdout + r.stderr);
    assert.match(r.calls, /^rt_claim flask$/m);
    assert.match(r.calls, new RegExp(`^rt_stack image ${PYTHON.replace(/[.]/g, '\\.')}$`, 'm'));
    assert.match(r.calls, /^rt_serve 8000 cd \/var\/www\/html\/app .*exec \.venv\/bin\/gunicorn --bind 0\.0\.0\.0:8000 /m);
    assert.doesNotMatch(r.calls + r.stdout, /ddev\.site/);
  });
}

test('Backup: SQLite\'s own backup of the app\'s database, checked; a dump that fails leaves no file', () => {
  const dir = tmp('dump');
  let r = bash('flask_export_db db.sqlite', { CWD: dir });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(r.calls, /src\.backup\(dst\)/);
  assert.match(r.calls, /instance\/flaskr\.sqlite/);
  assert.strictEqual(fs.readFileSync(path.join(dir, 'db.sqlite')).subarray(0, 15).toString(), 'SQLite format 3');
  r = bash('flask_export_db bad.sqlite', { CWD: dir, FAIL: 'dump' });
  assert.strictEqual(r.status, 1);
  assert.ok(!fs.existsSync(path.join(dir, 'bad.sqlite')));
});

test('Restore: a SQLite file checked whole first, then put in place through SQLite\'s own backup; anything else refused', () => {
  const dir = tmp('restore');
  fs.writeFileSync(path.join(dir, 'db.sqlite'), 'SQLite format 3\u0000fake');
  let r = bash('flask_import_db db.sqlite', { CWD: dir });
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(r.calls, /PRAGMA integrity_check/);
  r = bash('flask_import_db db.sqlite', { CWD: dir, FAIL: 'restore' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stderr, /as it was/);
  fs.writeFileSync(path.join(dir, 'x.txt'), 'not a database');
  assert.strictEqual(bash('flask_import_db x.txt', { CWD: dir }).status, 1);
});

test('the first feature names no framework in the words of a step', () => {
  const steps = read('testing/site.feature').split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  assert.ok(steps.length >= 6);
  for (const s of steps) assert.doesNotMatch(s, /flask|werkzeug/i, s);
});
