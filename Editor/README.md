# DocsGen Editor

Native macOS documentation editor, written in Myth. Each DocsGen folder is an app document and can use native macOS window tabs.

The sidebar uses Fire's actual `SolutionOutlineView`, `TreeController`, `Node` and `ImageAndTextCell` implementation. Files shows the project; Recents shows visited files in time groups. Every file is available for editing, without an Open Documents list. Editor buffers retain undo state while switching files.

The Markdown editor uses Fire's `FCESingleEditorCanvas`. The right pane runs the actual DocsGen site in WebKit, with its configured theme and assets. Local browser navigation selects the corresponding Markdown source; selecting a source updates the browser. External links open in the default browser.

## Build

Run from this directory:

```sh
train Build.train
DOCSGEN_EDITOR_CONFIGURATION=Release train Build.train
```

`DOCSGEN_EDITOR_EBUILD` selects a Myth-capable `EBuild.dll`; the default is the sibling `Elements-develop-myth/Bin/EBuild.dll`. The standard Elements checkout currently does not recognize Myth. The app references the sibling Fire editor projects and the existing native FireCoreApp/FireProjectSystem libraries and their dependencies. Build those Fire libraries first if their Debug/Release outputs are missing. The build does not change Fire source.

Outputs are `bin/Debug/macOS/DocsGen Editor.app` and `bin/Release/macOS/DocsGen Editor.app`. Train builds the matching DocsGen server, bundles its output, and signs and verifies the final bundle with the configured RemObjects Developer ID. The current packaged server is for Apple Silicon and requires the installed .NET 10 runtime, as DocsGenMacHelper does. The project declares macOS 12; runtime validation has been performed on the development Mac, not older macOS releases.

## Editing

- Autosave runs after 350 ms of inactivity and on focus loss. Command-S saves immediately and forces a preview refresh, including for clean files.
- Native folder observation detects external changes, including atomic replacement. Clean buffers reload; conflicts preserve both disk and editor text and require explicit resolution with Command-S.
- New Page and New Folder add appropriate `index:` entries and create missing parent indexes. Rename uses Fire's inline tree editing. Dragging an item to a folder moves it.
- Rename and move update explicit navigation references and local inline/reference Markdown links. Titles, hidden index markers, mount aliases, query strings, and fragments are retained. Code fences and inline code are excluded from rewriting.
- Move to Trash removes explicit navigation entries and keeps inbound prose links for manual repair. The project root and root index cannot be moved or deleted.
- Structural operations stay within the opened project. Names must follow DocsGen's whitespace-delimited navigation syntax. Symbolic-link entries are excluded from the tree.

## Tests

Run from `Tests`:

```sh
train Tests.train
```

The script runs the existing Afterhours EUnit runner with the Myth compiler. `AfterhoursBin` can override its default sibling checkout. Reports go to `Tests/bin/Afterhours.xml`. Tests use Oxygene in an Elements project and cover navigation/link rewriting, index creation, wildcard coverage, failed-operation rollback, exclusive creation, Recents time buckets, BOM/line-ending preservation, atomic external replacements and conflicts.

The opt-in server integration exposes `GET /__editor/manifest` and `POST /__editor/refresh`, protected by the per-process editor token. It listens only on loopback and exits when its input pipe closes. The manifest supplies resolved source paths and URLs, including mounted pages, plus the refresh revision. Ordinary DocsGen command-line behavior is retained.
