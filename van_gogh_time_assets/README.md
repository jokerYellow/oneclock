# Van Gogh Time App Dynamic Background Assets

## 图层顺序

1. `bg_base.png`
2. `skyMetalView`: `mask_sky.png` + `noise_flow_01.png`
3. `waterMetalView`: `mask_water.png` + `noise_flow_02.png`
4. `layer_moon.png` / `layer_moon_positioned.png`
5. `layer_big_stars_sheet.png`
6. `layer_cypress.png` / `layer_cypress_positioned.png`
7. 时间 UI Overlay

## 说明

- mask 白色区域表示 shader 生效。
- `positioned` 文件是全画布定位版，可直接叠加。
- 非 `positioned` 文件是裁切版，适合代码设置 frame。
- `bg_base_clean.png` 当前为首版底图副本；如果柏树视差幅度比较大，建议后续做精修补图。
