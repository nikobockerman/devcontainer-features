## Where the data lives

The feature mounts a Docker volume at `/mnt/poetry-persistent-cache` and
sets `POETRY_CACHE_DIR` to it. Poetry keeps the packages it downloads in
its cache directory, so they survive container rebuilds.

Poetry also creates its virtualenvs under the cache directory by default
(`virtualenvs.path` is `{cache-dir}/virtualenvs`). With this feature, the
project's virtualenvs are in the volume too and survive rebuilds. Their
names end in the Python version, such as `-py3.12`:

- If a rebuild brings a new Python minor version, Poetry creates a new
  virtualenv and leaves the old one in the volume. `poetry env list` shows
  them and `poetry env remove <python>` removes one.
- If a rebuild moves the interpreter but keeps the minor version, the
  virtualenv's link to Python breaks. The next Poetry command that uses
  the virtualenv, such as `poetry install` or `poetry run`, notices,
  removes it and creates a new one. Run `poetry install` to install the
  packages again.

To keep virtualenvs out of the volume, set `virtualenvs.in-project` to
`true`, for example with `"POETRY_VIRTUALENVS_IN_PROJECT": "true"` in
`containerEnv`. Poetry then creates the virtualenv in `.venv` in the
project folder. That folder is usually bind-mounted from the host, which
can make the virtualenv slower to use on macOS and Windows. Setting
`virtualenvs.path` moves virtualenvs elsewhere.

## How long the volume lasts

The volume is named `poetry-persistent-cache-${devcontainerId}`.
The Dev Containers CLI, which VS Code also uses, computes `devcontainerId`
from the labels that identify the dev container. By default those are the
project folder and the path of its `devcontainer.json` on the host. Its
`--id-label` option replaces them.

- The volume survives when the container is rebuilt, with or without
  cache, or removed. The new container gets the same volume and the same
  cache.
- Each project gets its own volume and its own cache. The feature has
  no option to share a volume between projects. A second clone or a git
  worktree of the same repository, a moved or renamed project folder, or
  another `devcontainer.json` starts with a new, empty volume.
- To find the volume of a container, list its mounts:

  ```sh
  docker container inspect --format '{{range .Mounts}}{{.Name}} {{end}}' <container>
  ```

  To start over with an empty volume, remove the container and that
  volume, then open the project again.

- On your own Docker host, nothing removes the volume automatically. It
  stays after the project and its container are deleted. (A GitHub
  Codespace deletes its volumes when the codespace is deleted.) To find
  volumes that no container uses, and remove them one by one:

  ```sh
  docker volume ls --filter dangling=true --filter name=poetry-persistent-cache-
  docker volume rm <volume name>
  ```

  A volume also shows up as dangling when you have only removed the
  container and plan to open the project again, so check each name before
  removing it. Since Docker 23, `docker volume prune` removes only
  anonymous volumes, so it leaves these named volumes alone.
  `docker volume prune --all`, and `podman volume prune` on Podman, remove
  them together with every other volume that no container uses.
