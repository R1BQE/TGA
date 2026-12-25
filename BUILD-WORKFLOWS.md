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

To trigger a workflow, update its matching marker file under `.github/build-triggers/` in a commit pushed to `dev`, and include the matching token in that commit message. The workflow listens only for changes to its own marker file (or its workflow definition), so ordinary source commits do not start these builds. For `[ci:all]`, update all six marker files in commits whose messages contain `[ci:all]`.

The `[ci:all]` token starts several independent, potentially long-running builds and should be used only when the full matrix is needed.
