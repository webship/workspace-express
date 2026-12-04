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
                    default="5.3.0",
                    choices=['5.3.0', '4.22.3'],
                    help='The line of Express of the demo app: 5.3.0, the latest, or 4.22.3, the last of 4 (its exact packages). [default %(default)s]')
parser.add_argument('-s', '--source',
                    default="",
                    help="A git repository of an Express app to build instead of the demo app; empty means the demo app. [default %(default)s]")
parser.add_argument('-r', '--ref',
                    default="",
                    help='A branch or a tag of that repository; empty means its default branch. [default %(default)s]')
parser.add_argument('-p', '--path',
                    dest='APP_PATH',
                    default="",
                    help='The folder of the app in that repository (where its package.json is); empty means its root. [default %(default)s]')
parser.add_argument('--start',
                    dest='START',
                    default="",
                    help="The command that starts an app of your own, from its folder: for example 'node server.js'. It listens on PORT (3000). [default: the demo app's]")
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help="Start the app (its packages installed at the first start) and check that it answers at its address.")
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help="Register the default accounts too, through the demo app's own form: webship-tester and webship-other, with the workspace's password (kept in memory while the app runs).")
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when it is ready.')
ARGEOF
