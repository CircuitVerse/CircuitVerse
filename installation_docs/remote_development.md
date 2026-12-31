## Remote Development Platform

---

### GitHub Codespaces
[GitHub Codespaces](https://docs.github.com/en/codespaces/overview) is a free platform that allows you to develop CircuitVerse in a cloud VS Code environment.

The dev container uses a slim Ruby 4.0.10 setup with PostgreSQL 17, Redis 8, Mailpit (email catcher on port `8025`), and cached bundle and Yarn volumes.

**Steps to setup**
1. Fork the repository
2. Open the forked repository
3. Click on the `Code` button
4. Click on `Create Codespace`
5. Wait for the dev container setup script (`.devcontainer/setup.sh`) to finish — it installs dependencies, prepares the development and test databases, seeds a fresh database, and generates JWT keys. It skips the `cv-frontend-vue` submodule.

**Starting the server**
- Run `./bin/dev` in the terminal to start Rails (port `3000`), asset watchers, and Sidekiq. Mailpit runs as a separate container service, so `./bin/dev` skips starting a local Mailcatcher process inside the dev container.
- Open port `3000` for the app and port `8025` for Mailpit.

**Restarting the server**
- Press `Ctrl+C` in the terminal to stop `./bin/dev`
- Run `./bin/dev` again

**Re-seeding the database**
- Seeds run automatically only when the database has no users. To force re-seeding, run `SEED=1 bash .devcontainer/setup.sh`.

**Running tests inside the container**
- Ruby (RSpec): `bundle exec rspec`
- JavaScript (Jest): `yarn test`

---

**Note:** You can also use the same workspace to work on multiple issues. Just make sure you create a new branch for each issue.
