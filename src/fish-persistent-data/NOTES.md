## Where the data lives

The feature mounts a Docker volume at `/mnt/fish-persistent-data` and
replaces the fish data directory, `~/.local/share/fish`, with a symlink to
it. Fish keeps its command history (`fish_history`) there, so the history
survives container rebuilds.

The feature always uses `~/.local/share/fish`. If `XDG_DATA_HOME` points
to another directory, for example set in the image or in
`devcontainer.json`, fish keeps its data there instead, and nothing is
persisted.

Fish keeps its configuration, including universal variables
(`fish_variables`), in `~/.config/fish`. The feature does not persist that
directory.

If the image already has something at `~/.local/share/fish`, the feature
moves it aside to `~/.local/share/fish-old` (or `fish-old.1` and so on) and
does not copy it into the volume.

## How long the volume lasts

The volume is named `fish-persistent-data-${devcontainerId}`.
The Dev Containers CLI, which VS Code also uses, computes `devcontainerId`
from the labels that identify the dev container. By default those are the
project folder and the path of its `devcontainer.json` on the host. Its
`--id-label` option replaces them.

- The volume survives when the container is rebuilt, with or without
  cache, or removed. The new container gets the same volume and the same
  history.
- Each project gets its own volume and its own history. The feature has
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
  docker volume ls --filter dangling=true --filter name=fish-persistent-data-
  docker volume rm <volume name>
  ```

  A volume also shows up as dangling when you have only removed the
  container and plan to open the project again, so check each name before
  removing it. Since Docker 23, `docker volume prune` removes only
  anonymous volumes, so it leaves these named volumes alone.
  `docker volume prune --all`, and `podman volume prune` on Podman, remove
  them together with every other volume that no container uses.

## Major changes in versions

### 2.0.0

- Move data from `/mnt/fish-persistent-data/fish` directory to the root of the
  mount point. This was done to simplify the logic a little bit and because
  the subdirectory doesn't add any value.
  A migration is included which moves the data to new location so that it
  remains available when this new version is updated to for a container that
  already had data created in the persistent volume by 1.\* version
- The logic for creating the symlink is moved from install.sh to a script that
  is run as onCreateCommand. This is done because VSCode Recovery container
  runs the install.sh but doesn't add the mount and doesn't run
  onCreateCommand. Therefore, in this scenario the fish data directory symlink
  was pointing to a non-existing location and fish wouldn't be able to use it
  for anything, not even as a non-persistent data directory. This only affects
  users who have fish-persistent-data as enabled in VSCode through
  `dev.containers.defaultFeatures` setting.
