# gl-transitions-crate

## 2.1.5

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.9.0

## 2.1.4

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.8.0

## 2.1.3

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.7.0

## 2.1.2

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.6.0

## 2.1.1

### Patch Changes

- Updated dependencies [[`910fa6a`](https://github.com/gl-transitions/gl-transitions/commit/910fa6a764e0031a8dbcb33cb55fae0497ad404f)]:
  - gl-transitions@3.5.0

## 2.1.0

### Minor Changes

- [#616](https://github.com/gl-transitions/gl-transitions/pull/616) [`b32a79c`](https://github.com/gl-transitions/gl-transitions/commit/b32a79c22932ce4f89ee8b52751dd211a32753df) Thanks [@gre](https://github.com/gre)! - Add `Transition::preview()`, the progress of the frame that best represents the transition as a still image.

### Patch Changes

- Updated dependencies [[`b32a79c`](https://github.com/gl-transitions/gl-transitions/commit/b32a79c22932ce4f89ee8b52751dd211a32753df)]:
  - gl-transitions@3.4.0

## 2.0.3

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.3.0

## 2.0.2

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.2.0

## 2.0.1

### Patch Changes

- Updated dependencies []:
  - gl-transitions@3.1.0

## 2.0.0

### Major Changes

- [#419](https://github.com/gl-transitions/gl-transitions/pull/419) [`ca6ced2`](https://github.com/gl-transitions/gl-transitions/commit/ca6ced29250520362b0646abc38ad8b91354e169) Thanks [@gre](https://github.com/gre)! - Twelve transitions that duplicated another one are removed. Each renders the same as, or very close to, the transition that replaces it with the given parameters:

  - `WipeLeft`, `WipeRight`, `WipeUp`, `WipeDown`: `DirectionalWipe` with `smoothness: 0` and `direction` `[-1, 0]`, `[1, 0]`, `[0, 1]` or `[0, -1]` (identical)
  - `BowTieVertical`: `BowTie` with its defaults
  - `Box`: `InsetWipe`, with `anchor` on the box's corner or at the center, and the new `reverse: true` for `rectIn: 1`
  - `LinearBlur`: `DefocusBlur`
  - `MosaicBlend`, `MosaicFade`: `Pixelize`
  - `ScaleIn`: `SimpleZoomOut` with `zoom_quickness: 1`
  - `RotateFade`: `RotateScaleFade` with `scale: 1`
  - `BlockDissolve`: `RandomSquares` with `smoothness: 0`

  `InsetWipe` gets a `reverse` parameter: the outgoing image shrinks into the rectangle, toward the anchor.

### Patch Changes

- Updated dependencies [[`ca6ced2`](https://github.com/gl-transitions/gl-transitions/commit/ca6ced29250520362b0646abc38ad8b91354e169)]:
  - gl-transitions@3.0.0

## 1.0.5

### Patch Changes

- Updated dependencies []:
  - gl-transitions@2.5.0

## 1.0.4

### Patch Changes

- Updated dependencies []:
  - gl-transitions@2.4.0

## 1.0.3

### Patch Changes

- Updated dependencies []:
  - gl-transitions@2.3.0

## 1.0.2

### Patch Changes

- Updated dependencies []:
  - gl-transitions@2.2.0

## 1.0.1

### Patch Changes

- Updated dependencies []:
  - gl-transitions@2.1.0

## 1.0.0

### Major Changes

- [#336](https://github.com/gl-transitions/gl-transitions/pull/336) [`bd4ee21`](https://github.com/gl-transitions/gl-transitions/commit/bd4ee21d57c1f09ec99bf6e4af50ebffbcf52ca2) Thanks [@gre](https://github.com/gre)! - gl-transitions 2.0 renames the transitions and makes them keep transparency. Every package takes the new names: update the names your code uses, with the tables below. The Swift package and the Android library follow the version of the npm package.

  **Names.** Every transition has a PascalCase name, checked by the lint along with the other naming rules (CONTRIBUTING.md, "Naming"): 45 names only change case, 34 get a clearer name. Two near-duplicates are removed: `CircleCrop` (the closest is `CircleIris`, an ellipse over a dark gray `backColor`) and `PuzzleRight` (the closest is `GridFlip`, with thicker dividers and a random order).

  **Transparency.** With transparent images (a layer to composite, a picture with an alpha channel), 29 transitions made pixels opaque; none does now, and `validate-transition.mjs` checks it (README.md, "Transparency"). With opaque images, every transition renders the same colors as before.

  - 13 transitions dropped the images' alpha (`HsvFade`, `FadeGrayscale`, `FlyEye`, `GlitchMemories`, `TangentMotionBlur`…) and now keep it; `GlowDissolve` returns straight RGBA instead of premultiplied.
  - Where no image is drawn, transitions return transparent instead of opaque black: `Cube`, `Swap`, `Doorway`, `StereoViewer`, `LeftRight`, `TopBottom`, `SimpleFlip`, `RotateScaleVanish`, `LissajousTiles`. Where alpha is ignored (most video), that is the same black.
  - Static noise (`TvStatic`, `StaticFade`, `StaticWipe`) covers the images, with their alpha. `Bounce`'s shadow darkens the incoming image instead of making it see-through.
  - `CircleIris`'s `backColor`, `FadeColor`'s `color` and `UndulatingBurnOut`'s `color` are now `vec4`, so they can be transparent: add an alpha of 1 to the values you pass (the Swift, Android and Rust packages reject a `vec3`).

  Thanks to @bradedelman, whose [#203](https://github.com/gl-transitions/gl-transitions/issues/203) raised the transparency problem.

  Renamed:

  | 1.x                    | 2.0                |
  | ---------------------- | ------------------ |
  | `AdvancedMosaic`       | `MosaicBlend`      |
  | `angular`              | `ClockWipe`        |
  | `BowTieWithParameter`  | `BowTie`           |
  | `burn`                 | `FlashFade`        |
  | `burn0`                | `BurnThrough`      |
  | `cannabisleaf`         | `LeafWipe`         |
  | `circle`               | `CircleIris`       |
  | `ColourDistance`       | `ColorDistance`    |
  | `coord-from-in`        | `ColorCoords`      |
  | `directional-easing`   | `DirectionalEased` |
  | `displacement`         | `DisplacementMap`  |
  | `dissolve`             | `GlowDissolve`     |
  | `DoomScreenTransition` | `DoomMelt`         |
  | `Drop_Zone_Flicker`    | `GlitchFlicker`    |
  | `EdgeTransition`       | `EdgeGlow`         |
  | `fragment`             | `Shatter`          |
  | `heart`                | `HeartWipe`        |
  | `luma`                 | `LumaWipe`         |
  | `mosaic_transition`    | `MosaicFade`       |
  | `old_tv_lost_signal`   | `TvLostSignal`     |
  | `parametric_glitch`    | `GlitchBands`      |
  | `perlin`               | `PerlinDissolve`   |
  | `polar_function`       | `FlowerWipe`       |
  | `Radial`               | `RadialWipe`       |
  | `randomNoisex`         | `NoiseDissolve`    |
  | `Rectangle`            | `RectangleCover`   |
  | `RectangleCrop`        | `RectangleIris`    |
  | `Revolve_Left`         | `Revolve`          |
  | `rotateTransition`     | `RotateFade`       |
  | `squareswire`          | `SquaresWipe`      |
  | `windowslice`          | `WindowSlices`     |
  | `x_axis_translation`   | `SlideAwayRight`   |
  | `ZoomLeftWipe`         | `ZoomWipeLeft`     |
  | `ZoomRigthWipe`        | `ZoomWipeRight`    |

  Case only:

  | 1.x                         | 2.0                         |
  | --------------------------- | --------------------------- |
  | `chessboard`                | `Chessboard`                |
  | `circleopen`                | `CircleOpen`                |
  | `colorphase`                | `ColorPhase`                |
  | `crosshatch`                | `Crosshatch`                |
  | `crosswarp`                 | `CrossWarp`                 |
  | `cube`                      | `Cube`                      |
  | `directionalwarp`           | `DirectionalWarp`           |
  | `directionalwipe`           | `DirectionalWipe`           |
  | `doorway`                   | `Doorway`                   |
  | `fade`                      | `Fade`                      |
  | `fadecolor`                 | `FadeColor`                 |
  | `fadegrayscale`             | `FadeGrayscale`             |
  | `flyeye`                    | `FlyEye`                    |
  | `hexagonalize`              | `Hexagonalize`              |
  | `HSVfade`                   | `HsvFade`                   |
  | `kaleidoscope`              | `Kaleidoscope`              |
  | `luminance_melt`            | `LuminanceMelt`             |
  | `morph`                     | `Morph`                     |
  | `multiply_blend`            | `MultiplyBlend`             |
  | `pinwheel`                  | `Pinwheel`                  |
  | `pixelize`                  | `Pixelize`                  |
  | `powerKaleido`              | `PowerKaleido`              |
  | `randomsquares`             | `RandomSquares`             |
  | `ripple`                    | `Ripple`                    |
  | `rotate_scale_fade`         | `RotateScaleFade`           |
  | `scale-in`                  | `ScaleIn`                   |
  | `splitSlideInHorizontal`    | `SplitSlideInHorizontal`    |
  | `splitSlideInOutHorizontal` | `SplitSlideInOutHorizontal` |
  | `splitSlideInOutVertical`   | `SplitSlideInOutVertical`   |
  | `splitSlideInVertical`      | `SplitSlideInVertical`      |
  | `splitSlideOutHorizontal`   | `SplitSlideOutHorizontal`   |
  | `splitSlideOutVertical`     | `SplitSlideOutVertical`     |
  | `squeeze`                   | `Squeeze`                   |
  | `static_wipe`               | `StaticWipe`                |
  | `swap`                      | `Swap`                      |
  | `tangentMotionBlur`         | `TangentMotionBlur`         |
  | `TVStatic`                  | `TvStatic`                  |
  | `undulatingBurnOut`         | `UndulatingBurnOut`         |
  | `wind`                      | `Wind`                      |
  | `windowblinds`              | `WindowBlinds`              |
  | `wipeDown`                  | `WipeDown`                  |
  | `wipeLeft`                  | `WipeLeft`                  |
  | `wipeRight`                 | `WipeRight`                 |
  | `wipeUp`                    | `WipeUp`                    |
  | `zoomInOut`                 | `ZoomInOut`                 |

### Patch Changes

- Updated dependencies [[`7dcf5a8`](https://github.com/gl-transitions/gl-transitions/commit/7dcf5a88d690994cda017b35a8bce70167b958dd), [`bd4ee21`](https://github.com/gl-transitions/gl-transitions/commit/bd4ee21d57c1f09ec99bf6e4af50ebffbcf52ca2)]:
  - gl-transitions@2.0.0

## 0.1.1

### Patch Changes

- [#311](https://github.com/gl-transitions/gl-transitions/pull/311) [`eb1dade`](https://github.com/gl-transitions/gl-transitions/commit/eb1dade4cedc54dd959661ce3dc3b3724faa2b65) Thanks [@gre](https://github.com/gre)! - The crate is now released by CI with each release of the gl-transitions npm package, and ships its CHANGELOG.md.

## 0.1.0

The first release of the `gl-transitions` crate on crates.io: the transitions of the gl-transitions npm package 1.76.1 as SkSL, WGSL, GLSL ES 3.00 and Metal sources, with typed parameters and uniform layouts.
