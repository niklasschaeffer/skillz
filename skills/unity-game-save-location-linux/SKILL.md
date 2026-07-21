---
name: unity-game-save-location-linux
description: Find where a Unity (Il2Cpp or Mono) game stores its savegames on Linux — persistentDataPath lives outside the game directory
---

# Finding Unity Game Savegames on Linux

Unity games do **not** store saves inside the game directory. On Linux they use the XDG persistent data path:

```
~/.config/unity3d/<CompanyName>/<ProductName>/
```

## Procedure

1. **Get the company and product names** from the game directory:
   ```
   cat "<game_dir>/<GameName>_Data/app.info"
   ```
   Output is two lines:
   ```
   <CompanyName>
   <ProductName>
   ```
   (e.g. `IncontinentCell` / `My Dystopian Robot Girlfriend`)

2. **Locate saves** at:
   ```
   ~/.config/unity3d/<CompanyName>/<ProductName>/
   ```
   Look for a `Saves/` subdirectory, or files with game-specific extensions (e.g. `.slot`, `.save`, `.sav`, `.json`).

3. **Also check** for a `prefs` file and `Player.log` in the same directory — Unity writes `PlayerPrefs` and runtime logs here too.

## Notes

- The `_Data` folder name matches the executable name: `Foo.x86_64` → `Foo_Data/app.info`.
- Il2Cpp games (with `GameAssembly.so`) and Mono games both use the same `app.info` convention.
- Some games add a warning file in their Saves dir telling you to use the in-game export feature instead of copying raw files — respect the game's guidance when it exists.
- If `app.info` is missing, fall back to searching `~/.config/unity3d/` for a directory named after the game or publisher.
