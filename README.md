**简体中文** | [English](README.en.md)

# nico's nextbots 快捷栏修改

把 nico's nextbots 的快捷栏扩容到 10 格，并让你按自己的喜好调整它的样子。

> 本项目的代码和文档完全由 **ChatGPT** 和 **Claude** 编写。

## 使用方法

在执行器中运行：

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/loader.lua"))()
```

或

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/nn_hotbar.luau"))()
```

脚本只在 nico's nextbots 及其测试服中生效，在其他游戏里会直接退出。

## 功能

### 两种扩容模式（二选一）

| 模式 | 说明 |
| --- | --- |
| 原生模式 | 让游戏自带的背包界面以 10 格加载。需要执行器支持 `hookmetamethod`。 |
| 重写模式 | 用脚本自绘的快捷栏替换原快捷栏，支持下面的全部外观设置。 |

### 重写模式的操作

- 数字键 `1`～`0` 装备或收起工具
- 手柄十字键左右切换工具
- 鼠标或触屏拖动来调整顺序
- 打开背包时，可以用手柄交换槽位

### 外观设置

- 布局：槽位大小、间距、位置、显示层级
- 槽位：圆角、颜色、描边
- 名称、编号、装备高亮：开关、大小、颜色
- 颜色支持 RGBA 滑块和十六进制输入

### 图标替换

- 输入贴花/图像 ID
- 选择执行器文件目录里的本地图片：PNG、JPG、GIF（支持动画）、BMP、TGA、TIFF
- WEBP、HEIC、HEIF、AVIF 能否显示取决于 Roblox 引擎能否解码
- 可以按槽位替换，也可以一次全部替换或恢复

本地图片功能需要执行器支持文件读写和 `getcustomasset`。

### 其他

- 菜单可拖动、最小化、搜索
- 设置自动保存到 `nnb_Hotbar_Config.json`
- 一键重置、一键卸载

## 注意

使用第三方执行器违反 Roblox 使用条款，可能导致账号受到处罚。请自行承担风险。

## 语言

脚本提供简体中文版（`nn_hotbar.luau`）和英文版（`nn_hotbar.en.luau`）。
