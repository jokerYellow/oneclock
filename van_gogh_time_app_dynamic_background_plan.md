# 梵高风时间 App 动态背景实现方案

## 1. 目标

将当前梵高风静态背景图升级为一个高级、低功耗、可循环、可交互的动态背景系统，用于时间 App 首页。

核心目标不是做一段视频，而是让画面呈现“活的油画”质感：

- 天空缓慢流动
- 星光轻微闪烁
- 月亮柔和呼吸
- 水面倒影轻微波动
- 前景产生微弱空间视差
- 整体动效克制、安静、高级

---

## 2. 技术选型

推荐使用：

```text
Core Animation + Metal + 少量 Core Motion
```

### Core Animation 负责

- 图层组织
- 透明度动画
- 缩放动画
- 光晕动画
- 粒子星尘
- UI 时间文字与卡片动效

### Metal 负责

- 天空笔触流动
- 水面波纹
- 局部 displacement 扰动
- 噪声流场动画
- 高性能 GPU 渲染

### Core Motion 负责

- 轻微陀螺仪视差
- 前景柏树、远山、水面不同层级移动

---

## 3. 资源分层

根据当前图片，建议最终资源包分为以下文件：

```text
Assets/VanGoghBackground/
├── bg_base_clean.png
├── layer_cypress.png
├── layer_moon.png
├── layer_big_stars.png
├── mask_sky.png
├── mask_water.png
├── mask_landscape.png
├── noise_flow_01.png
└── noise_flow_02.png
```

### 3.1 bg_base_clean.png

完整背景底图。

如果前景柏树需要做明显位移，底图中最好通过 inpainting 去掉柏树，补出后面的天空和湖面。

如果柏树只做 2～4px 的微弱视差，也可以直接使用原始完整图作为底图，不强制补图。

### 3.2 layer_cypress.png

前景柏树透明 PNG。

用途：

- 陀螺仪视差
- 极轻微呼吸式缩放
- 前景空间层级

建议动画：

```text
translationX: -4px ~ 4px
translationY: -3px ~ 3px
scale: 1.0 ~ 1.012
周期：18s ~ 30s
```

### 3.3 layer_moon.png

右上角月亮透明 PNG。

用途：

- 呼吸光晕
- 月光亮度变化
- 微弱旋转

建议动画：

```text
opacity: 0.88 ~ 1.0
scale: 0.985 ~ 1.015
glow opacity: 0.25 ~ 0.55
周期：6s ~ 9s
```

### 3.4 layer_big_stars.png

大星星透明 PNG，可包含若干主要星体。

用途：

- 闪烁
- 微旋转
- 局部高亮

建议动画：

```text
opacity: 0.65 ~ 1.0
scale: 0.96 ~ 1.04
每颗星随机 delay
周期：2.5s ~ 7s
```

### 3.5 mask_sky.png

天空区域黑白 mask。

白色区域表示允许 Metal shader 影响，黑色区域保持静止。

用途：

- 只让天空笔触流动
- 避免远山、村庄、水面被一起扭曲

### 3.6 mask_water.png

水面区域黑白 mask。

用途：

- 水波 displacement
- 倒影轻微横向扰动
- 金色水面反光闪动

### 3.7 mask_landscape.png

山体、村庄、地平线区域 mask。

用途：

- 保持画面稳定
- 可做极轻微远景视差
- 可作为天空和水面的边界保护

### 3.8 noise_flow_01.png / noise_flow_02.png

噪声纹理。

用途：

- Metal shader 中采样
- 控制天空笔触扰动
- 控制水面波纹变化

---

## 4. 渲染层级设计

推荐视图结构：

```text
VanGoghTimeBackgroundView
├── baseImageView                 // bg_base_clean.png
├── skyMetalView                  // 天空流动，使用 mask_sky
├── waterMetalView                // 水面波纹，使用 mask_water
├── distantLandscapeLayer         // 可选，远山/村庄轻微视差
├── moonLayer                     // layer_moon.png
├── bigStarsLayer                 // layer_big_stars.png
├── starParticleLayer             // CAEmitterLayer 星尘
├── cypressLayer                  // layer_cypress.png
└── timeUIOverlayView             // 时间、日期、天气、卡片
```

视觉层级从后到前：

```text
底图 → 天空流动 → 水面波纹 → 远景 → 月亮/星星 → 星尘 → 柏树 → UI
```

---

## 5. 动效设计

## 5.1 天空流动

天空是画面的灵魂，不建议简单整体旋转。

应该使用 Metal shader 做局部流场扰动：

```text
uv.x += noise(uv * scale + time * speed) * strength
uv.y += noise(uv * scale + time * speed) * strength
```

建议参数：

```text
speed: 0.015 ~ 0.035
strength: 0.004 ~ 0.012
scale: 1.5 ~ 3.0
周期感：20s ~ 40s
```

效果目标：

- 只看得到笔触在微微流动
- 不能让人感觉整张图在变形
- 动效必须非常慢

## 5.2 水面波纹

水面用横向 displacement 比纵向位移更自然。

建议 shader：

```text
wave = sin(uv.y * frequency + time * speed) * amplitude
uv.x += wave * mask
```

建议参数：

```text
amplitude: 0.002 ~ 0.008
frequency: 30 ~ 80
speed: 0.4 ~ 0.9
```

可叠加第二层噪声，让波纹不那么机械：

```text
uv.x += noise(uv * 8.0 + time * 0.1) * 0.003
```

效果目标：

- 金色倒影轻微抖动
- 湖面像在呼吸
- 不要出现海浪感

## 5.3 月亮呼吸

月亮不需要复杂动画，重点是光感。

动画：

```text
scale: 0.985 → 1.015 → 0.985
opacity: 0.9 → 1.0 → 0.9
glowOpacity: 0.25 → 0.55 → 0.25
```

周期：

```text
7s ~ 9s
```

使用 `CAMediaTimingFunction(name: .easeInEaseOut)`。

## 5.4 星光闪烁

大星星：使用透明 PNG 单独控制。

小星尘：使用 `CAEmitterLayer`。

建议粒子数量克制：

```text
birthRate: 0.4 ~ 1.2
lifetime: 6s ~ 12s
velocity: 2 ~ 8
alphaSpeed: -0.05 ~ -0.12
scale: 0.01 ~ 0.035
```

注意：星尘不能太多，否则会像廉价动态壁纸。

## 5.5 柏树视差

柏树是前景主体，建议用 Core Motion 控制轻微位移。

```text
x = roll * 4px
y = pitch * 3px
```

同时叠加极轻微 breathing：

```text
scale: 1.0 → 1.008 → 1.0
周期：20s ~ 28s
```

效果目标：

- 用户轻微移动手机时，前景和背景产生空间差
- 静止时也有极低频呼吸

---

## 6. 时间 UI 设计

背景非常复杂，因此时间 UI 必须足够克制。

建议：

```text
中心大时间：金色 / 象牙白渐变
字体：高对比衬线或优雅数字字体
容器：超薄玻璃蒙版
边框：低透明金色描边
阴影：深蓝色柔光
```

布局建议：

```text
顶部：App 名称 / 小图标
中部：大时间
中下：日期、星期、天气
底部：诗意提示卡片
```

UI 不应该抢过背景。整体应该像艺术馆里的时间装置。

---

## 7. 性能策略

### 7.1 帧率策略

默认目标：

```text
60 FPS
```

但背景动效可以降频：

```text
普通状态：30 FPS 也足够
用户交互 / 解锁瞬间：60 FPS
低电量模式：暂停 Metal 动态，只保留轻量 CA 动画
```

### 7.2 内存控制

图片尺寸不建议直接使用超大原图。

建议资源尺寸：

```text
iPhone 普通屏：1290 × 2796 或接近设备实际像素
通用资源：1440 × 3120
低内存设备：1080 × 2340
```

注意：多个全屏 PNG 图层会显著增加显存占用。

优先使用：

```text
一张底图 + 少量透明 PNG + mask + shader
```

不要切几十层。

### 7.3 暂停策略

以下情况暂停动态背景：

```text
App 进入后台
页面不可见
低电量模式开启
Reduce Motion 开启
设备过热
```

恢复前台时，使用淡入恢复，避免突然跳帧。

---

## 8. Swift 架构建议

### 8.1 核心类

```swift
final class VanGoghTimeBackgroundView: UIView {
    private let baseImageView = UIImageView()
    private let skyRenderer = SkyFlowMetalView()
    private let waterRenderer = WaterRippleMetalView()
    private let moonLayer = CALayer()
    private let starsLayer = CALayer()
    private let particleLayer = CAEmitterLayer()
    private let cypressLayer = CALayer()
    private let motionController = ParallaxMotionController()

    func startAnimation()
    func stopAnimation()
    func updateForReduceMotion(_ enabled: Bool)
    func updateForLowPowerMode(_ enabled: Bool)
}
```

### 8.2 Metal 渲染类

```swift
final class SkyFlowMetalView: MTKView {
    var sourceTexture: MTLTexture?
    var maskTexture: MTLTexture?
    var noiseTexture: MTLTexture?
    var time: Float = 0
    var strength: Float = 0.006
    var speed: Float = 0.02
}

final class WaterRippleMetalView: MTKView {
    var sourceTexture: MTLTexture?
    var maskTexture: MTLTexture?
    var time: Float = 0
    var amplitude: Float = 0.004
    var frequency: Float = 48
    var speed: Float = 0.65
}
```

### 8.3 状态控制

```swift
enum DynamicBackgroundMode {
    case full       // Metal + CA + Motion
    case balanced   // CA + reduced Metal
    case staticOnly // static image only
}
```

根据场景切换：

```swift
正常首页：full
低电量：balanced 或 staticOnly
锁屏小组件/Live Activity：staticOnly 或极轻量 CA
Reduce Motion：staticOnly
```

---

## 9. Metal Shader 方向

### 9.1 天空流动 Fragment Shader 伪代码

```metal
float2 uv = in.texCoord;
float mask = maskTexture.sample(sampler, uv).r;

float n1 = noiseTexture.sample(sampler, uv * 2.0 + float2(time * 0.015, time * 0.01)).r;
float n2 = noiseTexture.sample(sampler, uv * 4.0 - float2(time * 0.01, time * 0.02)).r;

float2 offset = float2(n1 - 0.5, n2 - 0.5) * strength * mask;
float4 color = sourceTexture.sample(sampler, uv + offset);

return color;
```

### 9.2 水面波纹 Fragment Shader 伪代码

```metal
float2 uv = in.texCoord;
float mask = waterMask.sample(sampler, uv).r;

float wave = sin(uv.y * frequency + time * speed) * amplitude;
float noise = noiseTexture.sample(sampler, uv * 8.0 + float2(time * 0.05, 0)).r - 0.5;

uv.x += (wave + noise * 0.003) * mask;

float4 color = sourceTexture.sample(sampler, uv);
return color;
```

---

## 10. 设计参数建议

| 模块 | 动画强度 | 周期 | 备注 |
|---|---:|---:|---|
| 天空流动 | 低 | 20–40s | 最重要，必须慢 |
| 水面波纹 | 中低 | 6–12s | 横向扰动为主 |
| 月亮呼吸 | 低 | 7–9s | 光晕变化 |
| 星光闪烁 | 低 | 2.5–7s | 随机 delay |
| 星尘粒子 | 极低 | 6–12s | 数量克制 |
| 柏树视差 | 极低 | 实时 + 20s | 不要晃 |

---

## 11. 第一阶段 MVP

先做最小可用版本，不要一开始复杂化。

### 资源

```text
bg_base.png
layer_cypress.png
layer_moon.png
mask_sky.png
mask_water.png
noise.png
```

### 动效

```text
天空：Metal noise displacement
水面：Metal ripple displacement
月亮：Core Animation glow
柏树：Core Motion parallax
星尘：CAEmitterLayer
```

### 暂不做

```text
每颗星单独动画
村庄灯光单独闪烁
复杂天气变化
昼夜切换
多主题皮肤
```

---

## 12. 第二阶段增强

### 12.1 根据时间变化

```text
清晨：天空偏靛蓝，星星淡出
白天：隐藏星空，变成梵高式蓝天云流
黄昏：加入橙金色渐变
夜晚：当前星夜主题
```

### 12.2 根据天气变化

```text
晴：星光更清晰
雨：水面波纹增强，加入玻璃雨滴
雾：远山透明度降低
风：柏树摆动幅度微增
```

### 12.3 交互

```text
轻触月亮：光晕扩散
滑动屏幕：星尘拖尾
长按背景：时间 UI 淡出，进入纯艺术模式
```

---

## 13. 风险与规避

### 风险 1：动效过强，变成廉价动态壁纸

解决：所有动画速度放慢，位移控制在极小范围。

### 风险 2：图层边缘露馅

解决：前景切图边缘保留柔和 feather；必要时补底图。

### 风险 3：Metal shader 把画面扭曲得太明显

解决：使用 mask，并将 strength 控制在 0.004～0.012 之间。

### 风险 4：耗电

解决：页面不可见时暂停；低电量模式降级；Reduce Motion 静态化。

### 风险 5：UI 可读性不足

解决：时间文字下方加深蓝半透明玻璃层和柔和阴影。

---

## 14. 最终推荐实现路线

```text
第 1 步：整理资源
第 2 步：搭建 VanGoghTimeBackgroundView
第 3 步：先实现静态分层
第 4 步：加入月亮呼吸和星尘
第 5 步：实现水面 Metal ripple
第 6 步：实现天空 Metal flow
第 7 步：加入 Core Motion 视差
第 8 步：接入时间 UI
第 9 步：做低电量 / Reduce Motion 降级
第 10 步：真机调参
```

最重要的调参原则：

```text
动效宁可弱，不要强。
周期宁可长，不要短。
局部宁可少，不要全图动。
```

高级感来自“画面在呼吸”，不是“画面在炫技”。

