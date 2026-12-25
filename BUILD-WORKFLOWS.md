# Build workflow triggers

The workflows on branch `dev` can be started by pushing a commit whose message contains one of the exact trigger tokens below. Ordinary commits do not start these builds.

| Commit message token | Workflow |
| --- | --- |
| `[ci:docker]` | Legacy Telegram Desktop Docker build image (`centos_env:latest`) |
| `[ci:deps]` | Debian 13 prebuilt dependency image (`tga-debian-build-env:stable`) |
| `[ci:debian]` | TGA Debian 13 amd64 build and `.deb` package |
| `[ci:linux]` | Linux build |
| `[ci:windows]` | Windows build matrix |
| `[ci:macos]` | macOS build |
| `[ci:all]` | All workflows above |

Examples:

- `Run TGA package [ci:debian]`
- `Refresh stable build image [ci:deps]`
- `Run complete build matrix [ci:all]`

The existing `workflow_dispatch` entry points remain available for manual runs in GitHub Actions. The Debian dependency image also retains its weekly scheduled refresh.

A trigger commit can be an empty commit: no source files need to be changed. The commit must be pushed to `dev`. Trigger tokens are intentionally checked in each job, so normal pushes to `dev` only evaluate the workflow and do not consume build minutes.

The `[ci:all]` token starts several independent, potentially long-running builds and should be used only when the full matrix is needed.
