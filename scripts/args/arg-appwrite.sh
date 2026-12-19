#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Make the console\'s first account administrator (administrator@example.com, the workspace\'s shared password) and the organization Webship. Without it the console asks for a first account itself.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, invite the default account developer (the role Developer) and make the project Shop: its users, the database Store with the table Orders and five rows, the bucket Documents with a file. What the test scenarios log in as and use.')
parser.add_argument('-v', '--appwrite-version',
                    default="",
                    help='The release tag of the official image appwrite/appwrite, 2.8.1 (the current one) by default. Example: --appwrite-version 2.8.1')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
