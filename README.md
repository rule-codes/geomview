# geomview

OFF, the text format of polygon models from the Geomview manual, read and written.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/geomview", branch: "main")`
- `.product(name: "Geomview", package: "geomview")`
- `.product(name: "Geomview OFF", package: "geomview")`
- `.product(name: "Geomview OFF Mesh", package: "geomview")`, which needs `traits: ["Mesh"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Geomview` (library)
- `Geomview OFF` (library)
- `Geomview OFF Mesh` (library)

## Traits

- `Mesh`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Geomview

- `Geomview` (enum)

### Geomview_OFF

- `Geomview.OFF` (struct)
- `Geomview.OFF.Comment` (struct)
- `Geomview.OFF.Dimension` (struct)
- `Geomview.OFF.Encoding` (enum)
- `Geomview.OFF.Error` (struct)
- `Geomview.OFF.Error.Place` (enum)
- `Geomview.OFF.Error.Reason` (enum)
- `Geomview.OFF.Face` (struct)
- `Geomview.OFF.Face.Color` (enum)
- `Geomview.OFF.Header` (struct)
- `Geomview.OFF.Prefix` (enum)
- `Geomview.OFF.Vertex` (struct)
- `Geomview.OFF.Vertex.Color` (struct)
