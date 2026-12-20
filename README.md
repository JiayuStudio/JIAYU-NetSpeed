# JIAYU NetSpeed · JIAYU 网速

> [!IMPORTANT]
> **许可更新｜MIT + No Claude（MITNC-1.0）**
>
> JIAYU STUDIO 对本项目自有且有权重新授权的内容采用 [MITNC-1.0](https://github.com/the-shop/mitnc/blob/main/LICENSE) 作为重新发行的许可，范围包括经核实后重新发布的历史版本，不只限于今后开发的版本。请以每份发行包随附的许可文件为准。已依法取得的旧版副本仍适用取得时的许可，第三方组件继续适用各自的许可。
>
> **Licensing update:** MITNC-1.0 applies to newly issued copies of eligible JIAYU STUDIO material, including historical versions when reissued with the new license. This notice does not revoke existing grants or change third-party licenses.

<p align="center"><img src="Assets/AppIcon.png" width="128" alt="JIAYU NetSpeed icon"></p>

轻量原生 macOS 菜单栏网速工具，实时查看上传与下载速度。

## 下载与安装

在本仓库 **Releases** 下载 `.pkg` 安装包或 `.zip` 应用压缩包。

- 支持 Apple Silicon（M 系列），macOS 13 或更新系统。
- PKG 将应用安装至 `/Applications/JIAYU 网速.app`；安装后从「应用程序」打开。
- ZIP 解压后可把应用拖入「应用程序」。
- 更新前请退出运行中的旧版。应用没有 Dock 图标，点击菜单栏网速打开设置。
- 应用采用 ad-hoc 签名，尚无 Developer ID 签名或 Apple 公证。

## 功能

- ↑ 上传 / ↓ 下载；速度模式（KB/s、MB/s）与速率模式（Kbps、Mbps）切换。
- 十进制单位：1 MB/s = 8 Mbps。
- 紧凑双行占位 70 点，整体居中；也支持水平单行。
- 0.5 / 1 / 2 / 3 秒刷新，可选择网络接口、菜单字体、登录启动。
- 自动统计 `en` 系列网卡，排除 `utun` 隧道以避免 VPN 重复计数；可单独选择隧道接口。
- 设置保存在本机，无遥测、无第三方运行依赖。
- 公开版默认使用系统字体，不捆绑商业字体。

显示的是实际网络流量（包含局域网），不是测速服务或网卡协商速率。累计流量在重启或切换接口时清零；长采样间隔不计入累计。系统启动项可能需要在系统设置中允许。

## 构建

安装 Xcode Command Line Tools，在 Apple Silicon Mac 上执行：

```sh
./build.sh
./package.sh
```

输出位于 `dist/`。构建时运行单位换算、接口采样与差分逻辑自检。打包后验证实际解包应用的签名、资源与自检结果。

## 开源来源与致谢

本项目实际改编了 **[jodacame/NetSpeed](https://github.com/jodacame/NetSpeed)** 的网卡计数读取代码，原作者 **jodacame**，上游许可 **MIT**。

基于提交 `fc15e8e01eeaa0f3649d1bd07d222d0563a6274f`。保留原始版权和许可文件，详情见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

本项目新增了中文设置、速度/速率切换、紧凑布局、接口差分和 VPN 排重、登录启动与安装打包；未包含上游的按应用流量统计和 popover 界面。

## 许可

源码按 [MIT License](LICENSE) 发布。上游代码的版权及许可声明一并保留。

## 字体说明

个人含字体版本的使用限制：**内置字体仅限非商业使用**，版权归原权利人，具体以字体授权条款为准。字体不适用本项目的 MIT 源码许可。

GitHub 公开发行版**不包含上述字体文件**，默认使用 macOS 系统字体，支持选择本机已安装字体。

免责声明：这个工具是通过 **AI 与人工协作**完成的。它原本只是我根据自己的需求制作的一个个人小工具。我保留这个代码仓库主要是为了方便以后备份和使用，同时也分享给社区，希望它能对其他同样在寻找简单实用工具的人有所帮助。
