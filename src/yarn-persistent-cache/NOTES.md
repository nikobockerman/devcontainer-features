## Where the data lives

The feature mounts a Docker volume at `/mnt/yarn-persistent-cache`, sets
`YARN_CACHE_FOLDER` to it and turns off Yarn's global cache with
`YARN_ENABLE_GLOBAL_CACHE=false`. Yarn then keeps the package archives it
downloads in the volume, so they survive container rebuilds. Without the
feature, Yarn 4 keeps them in its global cache, `~/.yarn/berry/cache`, and
Yarn 2 and 3 in the project's `.yarn/cache` folder. Yarn 1 also reads
`YARN_CACHE_FOLDER`, so it uses the volume as well.

Zero-installs projects commit their cache in the project's `.yarn/cache`
folder. The feature moves the cache folder to the volume, so the feature
does not work with them.

## How long the volume lasts

The volume is named `yarn-persistent-cache-${devcontainerId}`.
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
  docker volume ls --filter dangling=true --filter name=yarn-persistent-cache-
  docker volume rm <volume name>
  ```

  A volume also shows up as dangling when you have only removed the
  container and plan to open the project again, so check each name before
  removing it. Since Docker 23, `docker volume prune` removes only
  anonymous volumes, so it leaves these named volumes alone.
  `docker volume prune --all`, and `podman volume prune` on Podman, remove
  them together with every other volume that no container uses.
