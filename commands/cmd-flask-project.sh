#!/usr/bin/env bash

# workspace-name: Flask (tutorial app)

# Installed by the Flask plugin (plugins.sh --install flask); __WORKSPACE__ is the workspace it was installed into.
#
# Make a Flask app: the official tutorial app, Flaskr, at a line of Flask (3.1.3, the latest, or 2.3.3 with --line),
# or an app from its repository with --source (and --app naming its WSGI app), and serve it with gunicorn in Python
# 3.13's official image, its packages in a venv of the app's folder. Python, the app's language, runs in the app's
# container, never on the machine. With --install the app is started and checked; with --add-users its accounts are
# registered through its own form. The workspace is container-based (DDEV by default, at https://<name>.ddev.site);
# --runtime docker, podman or kubernetes builds it on Docker Compose, Podman or a Kubernetes cluster instead.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="flask";
distribution_title="Flask";
distribution_webroot="app";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/flask/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/flask/args/arg-flask.sh || exit 1 ;

shift $#;

flask_build ;
