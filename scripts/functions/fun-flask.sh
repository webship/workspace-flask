#!/usr/bin/env bash

# Flask for the Webship Workspace: make a Flask app (the official tutorial app, Flaskr, at a line of Flask, or an app
# from its repository), serve it with gunicorn in a container of its own, and wire the Flask step pack into the testing
# setup of that app.
#
# Placed by `plugins.sh --install flask` in core/scripts/plugins/flask/functions/, where bootstrap sources it after the
# core's own functions. Everything runs in containers, never on the host: Python is the app's language, and the app
# runs in Python 3.13's official image (by its digest), its packages in a venv of the app's folder (app/.venv), made
# at the first start from the builder's pinned list (.webship-flask/requirements.txt) and kept after.
#
# Its server is gunicorn, as the container's main process under an init, so a stop reaches it (Flask's own server is
# for development, and never used). Before it serves, the builder's prestart runs (for Flaskr: its database made when
# there is none, `flask init-db`).
#
# Its database, for Flaskr, is a SQLite file of the app (app/instance/flaskr.sqlite; --db names another). The plugin
# declares the core's database hook (webship/workspace#937, core 1.0.42) for it: flask_export_db (a consistent copy,
# SQLite's own backup through Python's sqlite3, never a copy of a file being written) and flask_import_db (the file
# checked first with PRAGMA integrity_check, then put in place through the same backup), which the row's Backup and
# Restore ask first.
#
# The runtimes:
#   - DDEV (the default): a generic project; the app is a service of the project (.ddev/docker-compose.flask.yaml),
#     and the router sends the project's address to it.
#   - Docker Compose, Podman and Kubernetes (--runtime docker, podman, kubernetes): the core's runtime layer
#     (webship/workspace#841): Python's image as the stack (rt_stack image), the app's server as the web container's
#     own (rt_serve).
# Lando and Docksal are not proven for it yet: asked for one, the builder says so and changes nothing.
#
# The project's folder: app/ (the app: Flaskr at its line, or a repository cloned with --source) and .webship-flask/
# (its requirements, its prestart, its line, which only you can read).
#
# A project of this builder is recognised by its mark (.ddev/config.flask.yaml on DDEV, `platform: flask` in
# compose.yaml elsewhere), and these names are the ones the core's tools look for:
#   set_flask_users          the default accounts                         (cmd-tools-add-users.sh <project> flask)
#   add_flask_users          register them through the app's own form      (the same tool, and --add-users)
#   cancel_flask_users       Flaskr has no way to stop an account: says so (cmd-tools-cancel-users.sh <project> flask)
#   testing_configure_flask  the step pack in the testing stack            (cmd-tools-testing.sh <project>)
#   flask_is_project, flask_export_db, flask_import_db, flask_db_extension
#                            the database hook                             (the row's Backup and Restore, core 1.0.42)

# The step pack an app is tested with, and the release line it is required at.
readonly FLASK_STEPS_PACKAGE='@webship-js/flask-steps';
readonly FLASK_STEPS_VERSION='^2.0.0';

# The lines of Flask the builder is proven with, and their exact packages (as the step pack's demo pins them).
readonly FLASK_LINES='3.1.3 2.3.3';
readonly FLASK_DEFAULT_LINE='3.1.3';
readonly FLASK_PACKAGES_3_1_3='Flask==3.1.3 Werkzeug==3.1.3 Jinja2==3.1.6 itsdangerous==2.2.0 click==8.5.1 blinker==1.9.0 MarkupSafe==3.0.4';
readonly FLASK_PACKAGES_2_3_3='Flask==2.3.3 Werkzeug==2.3.8 Jinja2==3.1.6 itsdangerous==2.2.0 click==8.5.1 blinker==1.9.0 MarkupSafe==3.0.4';
readonly FLASK_GUNICORN='gunicorn==23.0.0';

# Python 3.13's official image, pinned by digest (docker.io/library/python:3.13-slim).
readonly FLASK_PYTHON_IMAGE='docker.io/library/python@sha256:168d3a5d10f2152f8e8d77b6843ac82c22a846cfefeef7afdf9aa630404e82a7';

# The official tutorial app: pallets/flask's examples/tutorial (BSD-3-Clause), at the line's tag.
readonly FLASK_TUTORIAL_REPOSITORY='https://github.com/pallets/flask';

# The port gunicorn listens on, its workers, the app's folder, and the builder's own folder.
readonly FLASK_PORT='8000';
readonly FLASK_WORKERS='2';
readonly FLASK_APP='app';
readonly FLASK_OWN='.webship-flask';

# The extension of the plugin's own dumps (a SQLite database).
readonly FLASK_DB_EXTENSION='.sqlite';

# The runtimes an app is built on.
readonly FLASK_RUNTIMES='ddev docker podman kubernetes';

# The default accounts, the ones a scenario signs in as: registered through the app's own form. Accounts are
# configuration, made once on the site.
function set_flask_users() {
  users=(tester other);
  user_tester_name='webship-tester' ; user_tester_mail='tester@example.com' ; user_tester_password='dD.123123ddd' ;
  user_tester_fullname='' ; user_tester_role='user' ;
  user_other_name='webship-other' ; user_other_mail='other@example.com' ; user_other_password='dD.123123ddd' ;
  user_other_fullname='' ; user_other_role='user' ;
}

# The packages of a line.
function flask_packages() {
  case "${1:-${FLASK_DEFAULT_LINE}}" in
    3.1.3) echo "${FLASK_PACKAGES_3_1_3}" ;;
    2.3.3) echo "${FLASK_PACKAGES_2_3_3}" ;;
    *) return 1 ;;
  esac
}

function flask_runtime() {
  if declare -f runtime_of > /dev/null ; then runtime_of ; else echo 'ddev' ; fi
}

function flask_url() {
  if declare -f rt_url > /dev/null ; then rt_url ; else echo "https://${PROJECT_NAME}.ddev.site" ; fi
}

# Is this folder a project of the Flask builder?
function flask_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.flask.yaml" ] && return 0 ;
  declare -f rt_is_platform > /dev/null && rt_is_platform "${project_path}" flask ;
}

# The service of the project the app runs in (DDEV: its own service; another runtime: the web container).
function flask_app_service() {
  if [ "$(flask_runtime)" = 'ddev' ] ; then echo 'flask' ; else echo 'web' ; fi
}

# The app's database file, in the app's folder (.webship-flask/db holds its path; Flaskr's by default).
function flask_db_path() {
  local own ; own="$(cat "${FLASK_OWN}/db" 2> /dev/null)" ;
  echo "${own:-instance/flaskr.sqlite}" ;
}

# The command the app's container runs, from the project's root in it (/var/www/html): into app/, its venv made when
# it has none (the builder's requirements), the builder's prestart, then gunicorn, as the main process.
function flask_serve_line() {
  echo "cd /var/www/html/${FLASK_APP} && export HOME=/tmp && { [ -x .venv/bin/gunicorn ] || { python -m venv .venv && .venv/bin/pip install -q --disable-pip-version-check -r ../${FLASK_OWN}/requirements.txt ; } ; } && sh ../${FLASK_OWN}/prestart.sh && exec .venv/bin/gunicorn --bind 0.0.0.0:${FLASK_PORT} --workers ${FLASK_WORKERS} --access-logfile - \"\$(cat ../${FLASK_OWN}/wsgi)\"" ;
}

# The builder's own files (.webship-flask/), which only you can read: the app's requirements (the line's exact
# packages, or the app's own requirements.txt or its package, and gunicorn), its prestart, its WSGI app, its line and
# its database's path; for Flaskr, a secret key of the project's own (app/instance/config.py, kept on later builds).
function flask_write_own() {
  local project_path="$1" line="$2" wsgi="$3" tutorial="$4" own app ;
  own="${project_path}/${FLASK_OWN}" ; app="${project_path}/${FLASK_APP}" ;
  mkdir -p -m 700 "${own}" || return 1 ;
  ( umask 077
    if [ "${tutorial}" = yes ] ; then
      printf '%s\n' $(flask_packages "${line}") "${FLASK_GUNICORN}" '.' > "${own}/requirements.txt" ;
      printf '%s\n' '# Flaskr: its database made when it has none (flask init-db). Written by the Flask builder of the workspace.' \
        '[ -f instance/flaskr.sqlite ] || .venv/bin/flask --app flaskr init-db' > "${own}/prestart.sh" ;
      mkdir -p "${app}/instance" ;
      if [ ! -f "${app}/instance/config.py" ] ; then
        printf "# Flaskr's settings of this project, made by the Flask builder of the workspace: its secret key.\nSECRET_KEY = '%s'\n" "$(python3 -c 'import secrets; print(secrets.token_hex(32))')" > "${app}/instance/config.py" ;
      fi
    else
      if [ -f "${app}/requirements.txt" ] ; then printf '%s\n' "-r /var/www/html/${FLASK_APP}/requirements.txt" "${FLASK_GUNICORN}" > "${own}/requirements.txt" ;
      else printf '%s\n' '.' "${FLASK_GUNICORN}" > "${own}/requirements.txt" ; fi
      printf '%s\n' '# The app of a repository: nothing before it serves. Written by the Flask builder of the workspace.' ':' > "${own}/prestart.sh" ;
    fi
    printf '%s\n' "${wsgi}" > "${own}/wsgi" ;
    printf '%s\n' "${line}" > "${own}/line" ;
    printf '%s\n' "${DB_FILE:-instance/flaskr.sqlite}" > "${own}/db" ;
  ) ;
}

# What DDEV is told: the app's service (the plugin's docker-compose.flask.yaml), Python's image in .env, the mark.
function flask_write_ddev_config() {
  local project_path="$1" made="$2" from="${WORKSPACE_SCRIPTS}/plugins/flask" ;
  if [ ! -f "${from}/docker-compose.flask.yaml" ] ; then
    echo "docker-compose.flask.yaml is not in ${from}: install the plugin (plugins.sh --install flask)." ;
    return 1 ;
  fi
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cp "${from}/docker-compose.flask.yaml" "${project_path}/.ddev/docker-compose.flask.yaml" || return 1 ;
  printf 'FLASK_PYTHON_IMAGE=%s\n' "${FLASK_PYTHON_IMAGE}" > "${project_path}/.ddev/.env" || return 1 ;
  printf '%s\n' "# A Flask app in this project: its service (docker-compose.flask.yaml), Python's image in .env, the app in" \
    "# ../${FLASK_APP}/, the builder's files in ../${FLASK_OWN}/. Written by the Flask builder of the workspace; build again rather" \
    "# than editing by hand." "# app: ${made}" > "${project_path}/.ddev/config.flask.yaml" ;
}

# On another runtime than DDEV: the plugin's claim, Python's image as the stack, and the app's server.
function flask_runtime_config() {
  rt_claim flask || return 1 ;
  rt_stack image "${FLASK_PYTHON_IMAGE}" || return 1 ;
  rt_serve "${FLASK_PORT}" "$(flask_serve_line)" ;
}

# Wait until the app answers its front page (from inside its container), up to 6 minutes for a first start.
function flask_wait() {
  local attempt ;
  for attempt in $(seq 1 180) ; do
    if ddev exec -s "$(flask_app_service)" -d / "python -c \"import urllib.request; urllib.request.urlopen('http://127.0.0.1:${FLASK_PORT}/', timeout=5)\"" < /dev/null > /dev/null 2>&1 ; then return 0 ; fi
    sleep 2 ;
  done
  echo "The app does not answer at its front page." ;
  return 1 ;
}

# The app in app/: Flaskr at the line's tag, or the folder of a repository.
function flask_get_app() {
  local project_path="$1" line="$2" source="$3" ref="$4" app_path="$5" tmp ;
  local app="${project_path}/${FLASK_APP}" ;
  mkdir -p "${app}" ;
  if [ -z "${source}" ] ; then
    echo "Taking the official tutorial app (Flaskr) of Flask ${line}." ;
    curl -fsSL "${FLASK_TUTORIAL_REPOSITORY}/archive/refs/tags/${line}.tar.gz" | tar -xz -C "${app}" --strip-components=3 "flask-${line}/examples/tutorial" \
      || { echo "The tutorial app could not be taken." ; return 1 ; } ;
  else
    echo "Getting the app: ${source}${ref:+ at ${ref}}${app_path:+, its folder ${app_path}/}" ;
    tmp="$(mktemp -d)" ;
    git clone --quiet --depth 1 ${ref:+--branch "${ref}"} "${source}" "${tmp}/source" < /dev/null \
      || { rm -rf "${tmp}" ; echo "The app could not be cloned from ${source}${ref:+ at ${ref}}." ; return 1 ; } ;
    cp -a "${tmp}/source/${app_path:+${app_path}/}." "${app}/" ;
    rm -rf "${tmp}" "${app:?}/.git" ;
  fi
}

# Build an app from nothing: the project, the app, the builder's files, and with --install the app served and checked;
# with --add-users its accounts registered.
function flask_build() {
  trim_project_name ;
  local base_url runtime line="${LINE:-${FLASK_DEFAULT_LINE}}" ;
  runtime="$(flask_runtime)" ;
  if ! flask_packages "${line}" > /dev/null ; then
    echo "Flask ${line} is not a line this builder is proven with: ${FLASK_LINES}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${RUNTIME:-_none_}" != '_none_' ] && [ "${RUNTIME}" != "${runtime}" ] ; then
    echo "--runtime ${RUNTIME} needs a Webship Workspace with the container runtimes (webship/workspace#694): update the workspace, or build on DDEV." ;
    exit 1 ;
  fi
  case " ${FLASK_RUNTIMES} " in
    *" ${runtime} "*) ;;
    *) echo "A Flask app builds on DDEV, Docker Compose, Podman and Kubernetes for now (--runtime ddev, docker, podman or kubernetes), not on ${runtime}: that runtime is not proven for it yet. Nothing was changed." ; exit 1 ;;
  esac
  if ! declare -F export_project_db > /dev/null ; then
    echo "A Flask app's SQLite database is backed up and restored through the core's database hook: it needs Webship Workspace 1.0.42 or newer (webship/workspace#937). Update the workspace. Nothing was changed." ;
    exit 1 ;
  fi
  local source="${SOURCE:-}" ref="${REF:-}" app_path="${APP_PATH:-}" wsgi="${WSGI_APP:-}" ;
  if [ -n "${app_path}" ] && [ -z "${source}" ] ; then
    echo "--path names a folder of the repository given with --source: give --source too. Nothing was changed." ;
    exit 1 ;
  fi
  if [ -n "${source}" ] && [ -z "${wsgi}" ] ; then
    echo "An app of your own needs its WSGI app named with --app (for example: --app 'myapp:create_app()'). Nothing was changed." ;
    exit 1 ;
  fi
  if [[ "${app_path}" == /* ]] || [[ "/${app_path}/" == */../* ]] || [[ "${app_path}${source}${ref}${wsgi}${DB_FILE:-}" == *"'"* ]] || [[ "${DB_FILE:-}" == /* ]] || [[ "/${DB_FILE:-}/" == */../* ]] ; then
    echo "--source, --ref, --path, --app and --db take a repository, a branch or tag, a folder or a file inside the app, and its WSGI app. Nothing was changed." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  local tutorial=no made ;
  [ -z "${source}" ] && { tutorial=yes ; wsgi='flaskr:create_app()' ; } ;
  if [ "${tutorial}" = yes ] ; then made="the official tutorial app (Flaskr) of Flask ${line}" ; else made="${source}${ref:+ (${ref})}${app_path:+, ${app_path}/}" ; fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;
  drop_database ;
  rm -rf "${PROJECT_NAME:?}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  flask_get_app "${project_path}" "${line}" "${source}" "${ref}" "${app_path}" || exit 1 ;
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --auto < /dev/null || exit 1 ;
  base_url="$(flask_url)" ;
  flask_write_own "${project_path}" "${line}" "${wsgi}" "${tutorial}" || exit 1 ;
  if [ "${runtime}" == 'ddev' ] ; then
    flask_write_ddev_config "${project_path}" "${made}" || exit 1 ;
  else
    flask_runtime_config || { echo "The app's stack could not be written through the runtime layer." ; exit 1 ; } ;
  fi

  if [ "${INSTALL}" == 'yes' ] || [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Starting the project: ${made}${runtime:+ on ${runtime}}, its packages installed in its venv at the first start." ;
    ddev_up start -y < /dev/null || exit 1 ;
    flask_wait || exit 1 ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_flask_users ;
      add_flask_users || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} is served: ${made}, by gunicorn." ;
    echo "Go to ${base_url}" ;
  else
    echo "${doc_name} ${PROJECT_NAME} is ready: ${made}." ;
    if [ "${runtime}" = 'ddev' ] ; then echo "Serve it with: cd ${PROJECT_NAME} && ddev start   (or build with --install)" ;
    else echo "Serve it with Start in its row of the dashboard (or build with --install)" ; fi
  fi
  [ "${LAUNCH}" == 'yes' ] && ddev launch ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

function flask_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  if ! flask_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a project of the Flask builder." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Register the default accounts through the app's own register form (Flaskr's /auth/register), from inside the app's
# container: an account that is there already is said so. An app of your own registers its own way: said so.
function add_flask_users() {
  flask_enter_project || return 1 ;
  local user user_name user_password answer status=0 ;
  if [ "$(cat "${FLASK_OWN}/wsgi" 2> /dev/null)" != 'flaskr:create_app()' ] ; then
    echo "  The app is not the tutorial app: register its accounts its own way." ;
    cd ${WORKSPACE_ROOT}/${doc_name} ; return 0 ;
  fi
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "  User password: ${!user_password}";
    echo " ================================================================= ";
    answer="$(printf '%s\n%s\n' "${!user_name}" "${!user_password}" | ddev exec -s "$(flask_app_service)" -d / "python -c \"
import sys, urllib.parse, urllib.request
name, password = sys.stdin.read().split(chr(10))[:2]
data = urllib.parse.urlencode({'username': name, 'password': password}).encode()
with urllib.request.urlopen(urllib.request.Request('http://127.0.0.1:${FLASK_PORT}/auth/register', data=data), timeout=30) as a:
    print('there already' if 'already registered' in a.read().decode() else 'made')
\"" 2> /dev/null | tail -1)" ;
    case "${answer}" in
      made|'there already') echo "  ${answer}." ;;
      *) echo "  not made." ; status=1 ;;
    esac
  done
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

function cancel_flask_users() {
  echo "  The tutorial app has no way to stop an account from signing in: nothing was changed." ;
}

# ---------------------------------------------------------------------------------------------------------------------
# The database hook (webship/workspace#937): the row's Backup and Restore ask these first, on every runtime.
# ---------------------------------------------------------------------------------------------------------------------

function flask_db_extension() {
  echo "${FLASK_DB_EXTENSION}" ;
}

# A Python line run in the app's container, from the app's folder, its input passed on.
function flask_py() {
  ddev exec -s "$(flask_app_service)" -d "/var/www/html/${FLASK_APP}" "python -c \"$1\"" ;
}

# Write the app's SQLite database to <file>, in the project's folder: SQLite's own backup (a consistent copy while the
# app writes), through the app's container, onto the container's /tmp, then out through its input and output.
function flask_export_db() {
  local file="$1" db ; db="$(flask_db_path)" ;
  flask_py "import sqlite3, sys, tempfile, os
src = sqlite3.connect('file:${db}?mode=ro', uri=True)
t = tempfile.mktemp(suffix='.sqlite')
dst = sqlite3.connect(t)
src.backup(dst)
dst.close()
if '${file}'.endswith('.sql.gz'):
    import gzip
    c = sqlite3.connect(t)
    sys.stdout.buffer.write(gzip.compress(('\\n'.join(c.iterdump()) + '\\n').encode()))
else:
    sys.stdout.buffer.write(open(t, 'rb').read())
os.remove(t)" < /dev/null > "${file}" ;
  if [ ! -s "${file}" ] || { [ "${file%.sql.gz}" = "${file}" ] && [ "$(head -c 15 "${file}")" != 'SQLite format 3' ] ; } ; then
    echo "The database of $(basename "$(pwd)") could not be copied to ${file##*/}." >&2 ;
    rm -f "${file}" ;
    return 1 ;
  fi
  echo "The database of $(basename "$(pwd)") (SQLite, ${FLASK_APP}/${db}) is in ${file}." ;
}

# Put <file> back as the app's database: checked first (a SQLite database whose PRAGMA integrity_check answers ok), then
# put in place through SQLite's own backup, so a request of the app never reads half of it.
function flask_import_db() {
  local file="$1" db project answer ; db="$(flask_db_path)" ; project="$(basename "$(pwd)")" ;
  if [ "$(head -c 15 "${file}" 2> /dev/null)" != 'SQLite format 3' ] ; then
    echo "${file##*/} is not a SQLite database. Nothing was changed." >&2 ;
    return 1 ;
  fi
  answer="$(flask_py "import sqlite3, sys, tempfile, os
t = tempfile.mktemp(suffix='.sqlite')
open(t, 'wb').write(sys.stdin.buffer.read())
c = sqlite3.connect(t)
ok = c.execute('PRAGMA integrity_check').fetchone()[0]
if ok != 'ok':
    print('not whole: ' + ok); sys.exit(1)
dst = sqlite3.connect('${db}')
c.backup(dst)
dst.close(); c.close(); os.remove(t)
print('restored')" < "${file}" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | tail -1)" ;
  # (A runtime's exec may write a colour reset on its error output, which is read here with the answer: taken out.)
  if [ "${answer}" != restored ] ; then
    echo "${file##*/} did not go in (${answer:-no answer}). The database of ${project} is as it was." >&2 ;
    return 1 ;
  fi
  echo "The database of ${project} is now ${file##*/}." ;
}

# ---------------------------------------------------------------------------------------------------------------------
# The step pack in the testing stack
# ---------------------------------------------------------------------------------------------------------------------

# The step pack in the testing stack of an app of this builder: the pack in package.json, its step definitions in
# cucumber.js after webship-js's own, the app's address where the scaffold has its placeholder, the accounts the
# scenarios name (worldParameters.users: tester and other, their passwords from the environment, the workspace's by
# default), the errors the tutorial app's pages log (its missing favicon, and the 404 the first feature asks for, by
# their address), and, for the tutorial app, a first feature. Every part is skipped when it is already done.
function testing_configure_flask() {
  local project_path="$1";
  flask_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Flask: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi
  local tutorial=no address ;
  [ "$(cat "${project_path}/${FLASK_OWN}/wsgi" 2> /dev/null)" = 'flaskr:create_app()' ] && tutorial=yes ;
  address="$(cd "${project_path}" && PROJECT_NAME="${PROJECT_NAME:-$(basename "${project_path}")}" flask_url)" ;
  echo "Adding the Flask step pack (${FLASK_STEPS_PACKAGE} ${FLASK_STEPS_VERSION}).";
  python3 - "${project_path}" "${FLASK_STEPS_PACKAGE}" "${FLASK_STEPS_VERSION}" "${tutorial}" "${address}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, tutorial, address = sys.argv[1:6]

pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=2) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    entry = "'node_modules/%s/tests/step-definitions/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + entry + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + entry + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + entry)
    print('  cucumber.js: the step definitions of %s' % pack)

wp = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if wp and not re.search(r"^\s*users:\s*\{", src, re.M):
    indent = wp.group(1) + '  '
    users = ["users: {",
             "  tester: { username: process.env.FLASK_TESTER_USERNAME || 'webship-tester', password: process.env.FLASK_TESTER_PASSWORD || 'dD.123123ddd' },",
             "  other: { username: process.env.FLASK_OTHER_USERNAME || 'webship-other', password: process.env.FLASK_OTHER_PASSWORD || 'dD.123123ddd' },",
             "},"]
    src = src[:wp.end()] + '\n' + '\n'.join(indent + l for l in users) + src[wp.end():]
    print('  cucumber.js: the accounts tester and other (FLASK_TESTER_PASSWORD, FLASK_OTHER_PASSWORD)')
    wp = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)

if tutorial == 'yes' and wp and 'favicon' not in src:
    pattern = json.dumps('^Failed to load resource: the server responded with a status of 404 \\([^)]*\\) @ [^ ]+/(?:favicon\\.ico|webship-no-such-page)$')
    empty = re.search(r"(\bignore:\s*)(''|\"\"|null)", src)
    block = re.search(r"^([ \t]*)javascript:[ \t]*\{[ \t]*$", src, re.M)
    if empty:
        src = src[:empty.start(2)] + pattern + src[empty.end(2):]
    elif block:
        src = src[:block.end()] + '\n' + block.group(1) + '  ignore: ' + pattern + ',' + src[block.end():]
    else:
        indent = wp.group(1) + '  '
        src = src[:wp.end()] + '\n' + indent + "// The tutorial app ships no favicon, and the first feature opens a page it does not have: their 404s, by address." + '\n' + indent + 'javascript: { ignore: ' + pattern + ' },' + src[wp.end():]
    print('  cucumber.js: the 404s of /favicon.ico and of the page the first feature opens, let through by their address')

placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if address and placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the app (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF
  local feature="${WORKSPACE_SCRIPTS}/plugins/flask/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    if [ "${tutorial}" = yes ] ; then
      mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" && echo "  tests/features/site.feature: a first feature for the tutorial app" ;
    else
      echo "  Flask: the app is not the tutorial app, so no first feature is written: write one from what its pages show." ;
    fi
  fi
}
