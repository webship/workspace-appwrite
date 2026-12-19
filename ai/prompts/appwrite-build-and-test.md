Build an Appwrite site with its default accounts and its test project in a sites folder and prove it with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the Appwrite site named <name> at the release <2.8.1|X.Y.Z> with its default accounts and its test project in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a site somebody still needs
# the official images take about 6 GB on disk the first time (the console's alone is 2 GB); the site takes about 2 GB of memory (each container capped): check free -g and df -h / first, start it only with 4 GB free, build one site at a time
# nothing on the host: the back end and its databases run in their containers; only the self-hosted edition, no hosted service, no account anywhere
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-appwrite-project.sh <name> --appwrite-version <2.8.1|X.Y.Z> --install --add-users
   (the services of the release as services of the project, the first account, the account developer, the project Shop)
2. bash cmd-tools-appwrite-cli.sh <name>
   tell me the release, the address and the accounts it lists
3. bash cmd-tools-testing.sh <name>
   webship-js, the step pack, the users registry and tests/features/site.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/site.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/site.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release, how many scenarios and steps passed.
Then ask me whether to keep the site or remove it with: bash cmd-tools-remove.sh <name>
"""
```
