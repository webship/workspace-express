#!/usr/bin/env bash

# workspace-name: Express (demo app)

# Installed by the Express plugin (plugins.sh --install express); __WORKSPACE__ is the workspace it was installed into.
#
# Make an Express app: the step pack's own demo app at a line of Express (5.3.0, the latest, or 4.22.3 with --line),
# or an app from its repository with --source (and --start naming its start command), and serve it with Node.js in
# Node 24's official image, its packages installed in the app's folder, in production mode. Node.js, the app's language,
# runs in the app's container, never on the machine. With --install the app is started and checked; with --add-users
# the demo's accounts are registered through its own form. The workspace is container-based (DDEV by default, at
# https://<name>.ddev.site); --runtime docker, podman or kubernetes builds it on Docker Compose, Podman or a Kubernetes
# cluster instead.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="express";
distribution_title="Express";
distribution_webroot="app";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/express/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/express/args/arg-express.sh || exit 1 ;

shift $#;

express_build ;
