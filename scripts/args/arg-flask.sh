#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, and its project on the container runtime.')
parser.add_argument('--runtime',
                    dest='RUNTIME',
                    default="_none_",
                    choices=['ddev', 'docker', 'podman', 'kubernetes'],
                    help='The container runtime to build on: ddev (the default, or container.runtime of settings.yml), docker (Docker Compose), podman or kubernetes.')
parser.add_argument('--line',
                    dest='LINE',
                    default="3.1.3",
                    choices=['3.1.3', '2.3.3'],
                    help='The line of Flask: 3.1.3, the latest, or 2.3.3, the last of 2 (the exact packages of each). [default %(default)s]')
parser.add_argument('-s', '--source',
                    default="",
                    help="A git repository of a Flask app to build instead of the tutorial app; empty means the tutorial app. [default %(default)s]")
parser.add_argument('-r', '--ref',
                    default="",
                    help='A branch or a tag of that repository; empty means its default branch. [default %(default)s]')
parser.add_argument('-p', '--path',
                    dest='APP_PATH',
                    default="",
                    help='The folder of the app in that repository; empty means its root. [default %(default)s]')
parser.add_argument('--app',
                    dest='WSGI_APP',
                    default="",
                    help="The WSGI app gunicorn serves, for an app of your own: a module and its app or factory, for example 'myapp:create_app()'. [default: the tutorial app's]")
parser.add_argument('--db',
                    dest='DB_FILE',
                    default="",
                    help="The app's SQLite database, a file in the app's folder, for the row's Backup and Restore. [default: instance/flaskr.sqlite]")
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help="Start the app (its packages installed in its venv at the first start, its database made) and check that it answers at its address.")
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help="Register the default accounts too, through the tutorial app's own form: webship-tester and webship-other, with the workspace's password.")
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
ARGEOF
