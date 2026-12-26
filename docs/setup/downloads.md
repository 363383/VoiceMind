# 下载产物清单

这份清单记录本项目从网络下载到本机的产物。二进制文件留在项目中，但不提交到 Git；任何拿到本仓库的人都可以根据固定 URL 和 SHA-256 重新下载并校验。

## Docker Desktop

| 项目 | 值 |
| --- | --- |
| 用途 | 提供 macOS 上的 Linux 容器虚拟机与 Docker Engine |
| 版本 | Docker Desktop 4.103.0 |
| Build | 249122 |
| 平台 | Apple Silicon macOS |
| 项目内路径 | `.downloads/docker-desktop-4.103.0-249122/Docker.dmg` |
| 官方下载地址 | `https://desktop.docker.com/mac/main/arm64/249122/Docker.dmg` |
| 预期 SHA-256 | `2e2c002a2d9c0a673145115f3cdbe07fc2ab2e9166be269eb414f359f9d07f7e` |
| 安装位置 | `/Applications/Docker.app` |
| 项目内文件 | `/Users/zhangl/Documents/workspace/VoiceMind/.downloads/docker-desktop-4.103.0-249122/Docker.dmg` |
| 实际 SHA-256 | `2e2c002a2d9c0a673145115f3cdbe07fc2ab2e9166be269eb414f359f9d07f7e` |
| 执行状态 | 下载与 SHA-256 校验通过；Docker.app 已安装并通过代码签名验证 |

Docker Desktop 安装后，Docker CLI、Compose 插件和容器镜像属于应用及运行数据，不放进 Git 仓库。它们的位置和用途记录在 [环境初始化记录](001-environment.md) 中。

需要释放空间时，只删除已经完成安装且不再需要复验的 `.downloads/docker-desktop-4.103.0-249122/` 目录。项目脚本会按固定 URL 重新下载。

## 7-Zip 解包工具

当前命令沙箱无法调用 macOS 的磁盘镜像挂载服务，因此使用经 Homebrew 校验的 7-Zip 解包工具处理已经校验过的 Docker DMG。

| 项目 | 值 |
| --- | --- |
| 用途 | 读取并解包 Docker Desktop 的 DMG 安装包 |
| 版本 | Homebrew `sevenzip` 26.06_1，Apple Silicon macOS bottle |
| 下载命令 | `HOMEBREW_NO_AUTO_UPDATE=1 brew fetch --force-bottle sevenzip` |
| Homebrew 来源 | `https://ghcr.io/v2/homebrew/core/sevenzip/blobs/sha256:fa89c774500f79f27c4d50c5808f5c71b35343100781a0bceb8229c1f5097398` |
| 项目内文件 | `.downloads/sevenzip-26.06/sevenzip--26.06_1.arm64_sequoia.bottle.tar.gz` |
| 实际 SHA-256 | `fa89c774500f79f27c4d50c5808f5c71b35343100781a0bceb8229c1f5097398` |
| 项目内解压位置 | `.tools/sevenzip/sevenzip/26.06_1/libexec/7zz` |

7-Zip 没有安装到系统路径；后续脚本直接引用项目 `.tools/` 中的可执行文件。这是本次沙箱环境的替代路径，在普通的本机终端中优先使用系统 `hdiutil`。

