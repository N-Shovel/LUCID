# LUCID: The Four Doors of Waking

A first-person story game about waking up, built with Godot 4.7.

## Play in the browser

**[Play LUCID](https://n-shovel.github.io/LUCID/)**

The web build is deployed to GitHub Pages automatically whenever changes are merged into `main`.

## Controls

| Action | Key |
| --- | --- |
| Move | W A S D |
| Jump | Space |
| Sprint / Crouch | Shift / Ctrl |
| Interact | E |
| Pulse | Left mouse |
| Lens | Right mouse |
| Dawnbreak | Q |
| Echo call | F |
| Journal | Tab |
| Dialogue log | L |
| Pause | Esc |

## Workflow

- Day-to-day work goes on the `dev` branch.
- Open a pull request from `dev` into `main`. The PR runs a test web export.
- Merging the PR deploys the new build to the link above.

```sh
git checkout dev
git add .
git commit -m "Describe the change"
git push
gh pr create --base main --head dev --fill
```
