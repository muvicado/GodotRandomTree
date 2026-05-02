# Random Free Tree Renderer — Godot 4

A small Godot project for generating and rendering random-looking free trees in a clean pastel, GraphViz-like visual style.

<img width="875" height="618" alt="image" src="https://github.com/user-attachments/assets/64c6ce8e-6579-4658-893c-3c67082c1175" />

## Features

- GUI controls for:
  - tree order
  - random seed
  - regenerate
  - random seed
- Generates trees with:
  - max degree 4
  - many leaves, but not maximal
  - intentionally low visual symmetry / random vibe
- Renders:
  - pastel round nodes
  - black graph edges
  - numbered vertices
  - clean white background with subtle vignette

## Run

Open the folder in Godot 4.x and run the project.

Main scene:

```text
res://scenes/Main.tscn
```

## Files

```text
project.godot
scenes/Main.tscn
scripts/Main.gd
scripts/TreeCanvas.gd
```

## Notes

This does not call GraphViz directly. Instead, it uses a lightweight tree-layout algorithm inspired by GraphViz/Dot aesthetics:

1. Build a bounded-degree tree.
2. Choose a high-degree central-ish root.
3. Lay out leaves in DFS order.
4. Place internal nodes above the average of their children.
5. Add deterministic seed-based jitter.
6. Fit the result to the canvas.

That keeps it pure Godot and easy to adapt for live interaction, animation, export, or maze/grid embedding experiments.
