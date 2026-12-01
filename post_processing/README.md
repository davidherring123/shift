# Post-processing

Full-screen passes drawn over the game or menus. Each is a `canvas_item` shader on a
full-rect `ColorRect` in a `CanvasLayer` in `main.tscn`; `main.gd` decides when each
layer is visible.

| File | Used for |
| --- | --- |
| `crt.gdshader` | Gameplay CRT pass (`PostProcessing` layer, below the HUD and menus). Shown during non-pixelated levels. |
| `crt_menu.gdshader` + `crt_menu_material.tres` | Main-menu CRT pass (`MenuCRT` layer 30, above the menu UI). Shown only while the menu backdrop is up. Tune it in the material. |
| `crt_power_on.gdshader` + `crt_power_on.gd` + `crt_power_on_material.tres` | Shift original. TV switch-on over the menu (`MenuCRT/PowerOn`, drawn after the CRT rect): dark screen, a bright line, the picture opening, a fading flash. `main.gd` plays it when the menu backdrop is created; the backdrop's lantern lights about a second after it finishes. Timing is on the node (`delay`, `duration`), look in the material. |

## Credits

### CRT Visual Shader (`crt_menu.gdshader`)

- **Author:** Lord0Sanz
- **Source:** [godotshaders.com: CRT Visual Shader godot 4.0+](https://godotshaders.com/shader/crt-visual-shader-godot-4-0/)
- **Repository:** <https://github.com/Lord0Sanz/CRT-VISUAL-SHADER-GODOT-4.0->
- **License:** MIT (per the author and godotshaders.com's licence terms for shader code)
- **Changes:** code unchanged apart from comments and indentation. Our tuning lives in
  `crt_menu_material.tres`: resolution 854 × 480, warp 0.5, roll distortion 0.02,
  aberration 0.015, and static 0.04, softened so menu text stays readable.

MIT License text, as it applies to that shader:

```
Copyright (c) Lord0Sanz

Permission is hereby granted, free of charge, to any person obtaining a copy of this
software and associated documentation files (the "Software"), to deal in the Software
without restriction, including without limitation the rights to use, copy, modify,
merge, publish, distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to the following
conditions:

The above copyright notice and this permission notice shall be included in all copies
or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A
PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF
CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE
OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```
