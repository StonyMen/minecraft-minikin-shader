# Miniature Shader（Stony 修改版）

基于 [Miniature Shader](https://github.com/mateuskreuch/minecraft-miniature-shader)（原作者 mateuskreuch）制作。
这是一个个人维护的分支，只针对 Minecraft 1.21+ 和 Iris 做适配、重构与调优。

## 与原版的不同

- **视觉**：云层参与光照并随天气变暗，新增彩色阴影与半透明阴影，末地闪光期间会像主世界一样产生方向光与投影。
- **版本**：只支持 1.21+ 和 Iris，不再兼容 OptiFine，也不再支持 1.21 以下版本。
- **模组**：保留 Iris 专属特性与 Tweakeroo 的亮度兼容，移除 Voxy 与 Colorwheel 的兼容代码。
- **代码**：程序入口按维度拆分、公共函数收进 `common/`、常量集中到 `shader.h`，并附一个静态自检脚本。
- **修复**：修复附魔光效缺失、日月渲染出现在雾前、末地传送门失效，以及下界和末地残留的原版圆形实体阴影。
