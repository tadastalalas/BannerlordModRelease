# Bannerlord Mod Release

Builds my Mount & Blade II: Bannerlord mods on GitHub and publishes new versions on Nexus Mods. Every mod only calls the shared
workflow, so a fix is made once.

- Every push builds the mod and attaches the zip to the run.
- A `Version` in the csproj that is higher than the one on Nexus is published: file, page version, changelog and description.
  The file on Nexus is called `<ModuleId> for <game version>`, for example `ServeAsSoldier for 1.5.8`.
  The commit gets the tag `v<version>`, and the Discord channel gets a message with the changelog and the link.
- The build stops when the DLL named in SubModule.xml needs the DLL of a mod that is only optional there (MCM, Harmony,
  UIExtenderEx, ButterLib): the game would stop at launch without that mod.
- A push without a new version publishes no file. It only updates the description when that has changed.

## In a mod
`.github/workflows/release.yml`:
```yaml
name: Build and release

on:
  push:
    branches: [main]

jobs:
  release:
    uses: tadastalalas/BannerlordModRelease/.github/workflows/release.yml@main
    permissions:
      contents: write
    secrets:
      NEXUSMODS_API_KEY: ${{ secrets.NEXUSMODS_API_KEY }}
      DISCORD_WEBHOOK: ${{ secrets.DISCORD_WEBHOOK }}
```

It needs one csproj in the main folder with `Version` (four numbers, the first three are the game version), `ModuleId` and
`ModuleUrl`, a part for the version in `_Module/Changelog.txt`, and a `NexusDescription.txt` that mentions `v<version>`.

Optional, below `uses` as `with:`

| Input | Default | For |
|---|---|---|
| `archive-old` | `true` | `false`: the old version is not archived |
| `allow-lower-version` | `false` | `true`: publish although the version on Nexus is higher |
| `file-id` | the only active file | a page with more than one active file |

## License
[MIT](LICENSE)
