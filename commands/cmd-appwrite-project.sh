#!/usr/bin/env bash

# workspace-name: Appwrite (the self-hosted back end, with its test project)

# Installed by the Appwrite plugin (plugins.sh --install appwrite); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the open-source back end Appwrite in containers: its self-hosted edition from the official images at
# the current release, the compose file of its own installer turned into services of the project at
# https://<name>.ddev.site (each capped in memory, about 2 GB in all). With --install the console's first account is
# administrator, owner of the organization Webship; with --add-users also the account developer (the role Developer)
# and the project Shop (its users, the database Store with the table Orders and five rows, the bucket Documents).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="appwrite";
distribution_title="Appwrite";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/appwrite/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/appwrite/args/arg-appwrite.sh || exit 1 ;

shift $#;

appwrite_build ;
