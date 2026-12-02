# GL Transitions — Agent Guidelines

This repository hosts the `gl-transitions` collection (`transitions/*.glsl`), multi-target shader translators/validators (`scripts/`), and packages for JS/npm, React Native Skia, Remotion, Rust, Swift, and Android.

## Key references

- Specification & collection policy: [README.md](README.md)
- Contribution, naming, continuity, transparency & dev workflow: [CONTRIBUTING.md](CONTRIBUTING.md)
- Review rules for `transitions/**`: [.github/instructions/transitions.instructions.md](.github/instructions/transitions.instructions.md)
- Tooling & target compilers: [scripts/README.md](scripts/README.md)

## Rules when working on `transitions/`

- Follow all rules in [CONTRIBUTING.md](CONTRIBUTING.md) and [.github/instructions/transitions.instructions.md](.github/instructions/transitions.instructions.md):
  - **Naming**: PascalCase, acronyms as words (no 3 capitals in a row), unique ignoring case, no filler (`Transition`, `Effect`, `Simple`, etc.), describes what the viewer sees, follows family conventions (`*Wipe`, `Glitch*`, `*Dissolve`, `*Fade`). Check with `node scripts/checks/transition-names.mjs <Name>`.
  - **Transparency**: preserve image alpha, return `vec4(0.0)` where no image is drawn, and expose fill colors as `vec4` uniforms with `@color`.
  - **Continuity**: never use early-return guards on `progress` (e.g. `if (progress <= 0.0)` / `if (progress >= 1.0)`); converge smoothly via math.
  - **Comments**: explain *why*, not *what* (no dividers or step-by-step narration); keep header metadata (`Author`, `License`, `Description`, `Tags`, `Preview`) and parameter hints (`@range`, `@color`, `@param`, `// = default`).
- Validate and lint transitions after edits:
  - `pnpm run lint`
  - `pnpm run validate -t transitions/<Name>.glsl`

## Releases & Changesets

- Changes limited to `transitions/*.glsl` do not need a changeset.
- Changes to published packages, build scripts, or the public `skills/gl-transitions/` skill require a changeset (`pnpm changeset`).
