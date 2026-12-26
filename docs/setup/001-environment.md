# 第一步：开发环境初始化记录

## 目标

第一条可验收的技术路径是：

> 在 Linux 容器中用 JDK 21 和 Maven 编译测试项目，并让 Spring Boot 连接独立的 PostgreSQL 容器。

这一阶段不实现业务接口。完成的判断标准是环境本身可重复、可解释、可复查。

## 记录原则

- 命令记录在项目文档或可重复执行的脚本中，不依赖会话临时输出。
- 每次执行都写明目的、预期效果和实际结果。
- 下载文件保存在项目 `.downloads/` 中，或者明确记录其本机位置。
- 安装包记录官方来源和 SHA-256；镜像、Maven 依赖记录其所属工具与缓存位置。
- 失败尝试同样保留，因为失败和修正过程也是学习记录。
- 数据库密码放在被 Git 忽略的 `.env` 中，不写进提交历史。

## 已发生的尝试与修正

以下记录是在用户提出“全过程留痕”之前已经执行的尝试。它们没有被删除，而是按实际结果补记。

| 顺序 | 目的 | 执行内容 | 实际结果 | 结论 |
| --- | --- | --- | --- | --- |
| 1 | 确认项目起点 | 查看目录和文件清单 | 只有开发方案文档，没有工程代码或 Git 仓库 | 从空环境初始化 |
| 2 | 确认宿主机能力 | 查看系统、架构和 Docker 命令 | macOS arm64；Docker、Compose 尚未安装 | 需要安装桌面容器运行时 |
| 3 | 避免系统级安装 | 尝试用 Homebrew 安装 `docker`、`docker-compose`、`colima` | 系统目录无写权限 | 放弃该路线 |
| 4 | 安装 Docker Desktop | `brew install --cask docker` | Homebrew 更新项目没有目录权限，安装未完成 | 先解决安装权限 |
| 5 | 获取安装包 | `brew install --cask docker-desktop` | 下载包存在，但解压失败 | 不能把“下载过”当作“安装成功” |
| 6 | 定位下载失败 | 对 Homebrew 缓存包执行 `xz -t` | 返回 `Compressed data is corrupt` | 哈希匹配前不能使用该文件 |

第 6 步检查的旧文件位于：

```text
/Users/zhangl/Library/Caches/Homebrew/downloads/c0d61ccb965e867cdd9aa62c38a42b6aabb55f07ee21ff484622b5a185654466--Docker.dmg
```

这份缓存是损坏的，不会用于后续安装。新的可信下载将直接保存在项目目录，并用固定 SHA-256 校验。

## 开发环境文件

| 文件 | 作用 |
| --- | --- |
| `docker/Dockerfile.dev` | 创建带 JDK 21、Maven 和基础命令行工具的 Linux 开发容器 |
| `docker-compose.yml` | 编排开发容器与 PostgreSQL 容器，并提供持久化卷 |
| `.devcontainer/devcontainer.json` | 让 VS Code 复用 Compose 中的 `workspace` 服务 |
| `.env.example` | 可提交的本地配置模板 |
| `.env` | 当前机器的实际配置，已被 Git 忽略 |
| `scripts/install-docker-desktop.sh` | 将下载包保留在项目内、校验哈希并安装 Docker Desktop |

## 实际执行记录

### 7. 将安装包保存到项目并校验

目的：不再使用损坏的 Homebrew 缓存，并确保任何人能确认下载内容就是预期的 Docker Desktop 安装包。

脚本：`scripts/install-docker-desktop.sh`

实际结果：

- 官方安装包保存到 `.downloads/docker-desktop-4.103.0-249122/Docker.dmg`。
- `curl` 返回成功，下载大小约 550 MB。
- `shasum -a 256` 校验返回 `OK`。
- 实际 SHA-256 为 `2e2c002a2d9c0a673145115f3cdbe07fc2ab2e9166be269eb414f359f9d07f7e`。

### 8. 挂载失败后的处理

目的：把有效安装包中的应用放进 `/Applications`。

实际尝试：

1. `hdiutil attach` 返回 `设备未配置`。
2. `open .../Docker.dmg` 返回 `No compatible executable was found`。

结论：下载包校验正确，失败来自当前命令环境不能调用 macOS 图形挂载服务。因此改用项目内可复现的 7-Zip 解包方案，没有修改或重新签名 Docker 应用。

### 9. 准备项目内解包工具

目的：解包已校验的 DMG，同时让工具本身也有固定版本、来源和 SHA-256。

实际命令：

```bash
HOMEBREW_NO_AUTO_UPDATE=1 brew fetch --force-bottle sevenzip
```

随后将 Homebrew 下载到本机的 bottle 复制到项目的 `.downloads/sevenzip-26.06/`，并解压到 `.tools/sevenzip/`。版本、来源、路径和 SHA-256 见 [下载产物清单](downloads.md)。

### 10. 解包并恢复相对链接

目的：得到完整的 Docker.app。7-Zip 26.06 拒绝对 8 个“指向另一个符号链接”的相对链接解包，并留下零字节占位文件。

处理方式：

1. 用 7-Zip 将 DMG 解到项目 `.downloads/docker-desktop-4.103.0-249122/extracted/`。
2. 根据工具给出的链接目标，恢复这 8 个相对符号链接。
3. 将零字节占位文件移出应用包，保存到同一版本的 `7zip-placeholders/` 目录作为过程证据。

第一次验证失败，因为占位文件仍留在应用包内，系统判定“sealed resource is missing or invalid”。移出后重新验证，说明失败原因和修正都符合预期。

### 11. 验证并安装 Docker Desktop

目的：确认解包结果仍是 Docker 官方签名应用，再安装到本机。

实际结果：

- `codesign --verify --deep --strict --verbose=2` 对项目内应用和 `/Applications/Docker.app` 均通过。
- 系统输出包含 `valid on disk` 和 `satisfies its Designated Requirement`。
- `scripts/install-docker-desktop.sh` 返回成功，安装位置为 `/Applications/Docker.app`。
- Docker 客户端自身的版本输出为 Docker Engine Community `29.10.2`。

### 12. 启动 Docker Desktop 与验证引擎

目的：让 Docker Engine 和 Compose 可用，并确认 CLI 连接的是本机桌面应用。

实际结果：

- 用户在 Docker Desktop 图形界面完成首次启动和授权。
- Docker Desktop 左下角显示 `Engine running`。
- `docker version` 同时返回 Client 和 Server。
- Docker Desktop 版本为 `4.103.0 (249122)`，Engine 版本为 `29.10.2`，服务端平台为 `linux/arm64`。
- Docker Compose 版本为 `v5.8.1`。

### 13. 第一次 Compose 构建

目的：拉取 PostgreSQL 17 Alpine 镜像，构建 JDK 21 + Maven 的 `workspace` 镜像并创建容器。

实际结果：

- `docker compose config --quiet` 通过。
- `docker compose up -d --build` 下载并保存了 `postgres:17-alpine` 镜像。
- 第一次构建在安装 Ubuntu 软件包时被用户中断，Docker Desktop 中已有镜像但还没有创建应用容器。
- 中断后，用户要求后续涉及 Docker Desktop 的操作必须在界面中可见；之后已将 Docker Desktop 切到前台并在 Containers 页面核对结果。

### 14. 修复 Maven 用户目录

目的：开发容器以非 root 的 `vscode` 用户运行，Maven 不应写入 `/root/.m2`。

问题证据：

- Docker Desktop 的 `workspace` 日志出现 `/root/.m2/copy_reference_file.log` 权限错误。
- `docker/Dockerfile.dev` 继承了 Maven 基础镜像的 `MAVEN_CONFIG=/root/.m2`。

修正方式：

- 在 Dockerfile 中把 `MAVEN_CONFIG` 和 `MAVEN_USER_HOME` 设为 `/home/vscode/.m2`。
- 创建 `/home/vscode/.m2`，属主设为 `vscode`。
- 将 Compose 的 Maven 缓存卷改为 `maven_repository_vscode`，让新卷从带有正确权限的目录初始化。

### 15. 重建并核对开发容器

目的：验证权限修复生效。

执行命令：

```bash
docker compose up -d --build workspace
docker compose exec -T workspace bash -lc \
  'whoami; java -version; mvn -version; printf "MAVEN_CONFIG=%s\n" "$MAVEN_CONFIG"; test -w /home/vscode/.m2 && echo maven-cache-writable'
```

实际结果：

- 用户为 `vscode`。
- Java 为 OpenJDK `21.0.7`。
- Maven 为 `3.9.9`。
- `MAVEN_CONFIG=/home/vscode/.m2`。
- Maven 缓存目录可写，重建后的容器日志不再出现 `/root/.m2` 权限错误。

### 16. 编译与自动化测试

目的：验证 Linux 容器中的 Java 21 编译、Spring Boot 上下文启动和 PostgreSQL 连接。

执行命令：

```bash
docker compose exec -T workspace mvn clean verify
```

实际结果：

- 5 个 Maven Reactor 项目全部 `SUCCESS`。
- 构建总耗时 48.282 秒，最后输出 `BUILD SUCCESS`。
- `DatabaseConnectivityTest` 通过：HikariCP 建立真实 PostgreSQL 连接，执行 `SELECT 1`。
- `VoiceMindApplicationTest` 通过：Spring Boot 应用上下文能够加载。
- Surefire 汇总：`Tests run: 2, Failures: 0, Errors: 0, Skipped: 0`。

### 17. 启动应用并验证健康接口

目的：确认打包后的 Spring Boot 应用可以运行，宿主机的 8080 端口能访问，并且健康检查真实访问 PostgreSQL。

启动命令：

```bash
docker compose exec -d workspace \
  java -jar voicemind-app/target/voicemind-app-0.1.0-SNAPSHOT.jar
```

宿主机检查：

```bash
curl --noproxy '*' http://127.0.0.1:8080/actuator/health
```

实际返回的核心内容：

```json
{
  "status": "UP",
  "components": {
    "db": {
      "status": "UP",
      "details": {
        "database": "PostgreSQL",
        "validationQuery": "isValid()"
      }
    }
  }
}
```

### 18. Docker Desktop 图形界面验收

目的：确认这些操作确实显示在用户看到的 Docker Desktop 中，而不只是隐藏在终端结果里。

实际界面状态：

- `Containers` 页面显示 Compose 项目 `voicemind`。
- 项目路径显示为 `/Users/zhangl/Documents/workspace/VoiceMind`。
- 展开后可以看到运行中的 `postgres` 和 `workspace`。
- `postgres` 使用 `postgres:17-alpine`，映射 `5432:5432`。
- `workspace` 使用 `voicemind-workspace`，映射 `8080:8080`。

## 第一步验收结果

第一阶段环境初始化已通过验收：

- Docker Desktop 的 Linux Engine 正常运行。
- Compose 项目 `voicemind` 包含真实运行的 `workspace` 和 `postgres` 容器。
- Linux 容器中 Java 21、Maven 和持久化依赖缓存可用。
- 多模块工程编译成功。
- Spring Boot 上下文测试通过。
- PostgreSQL 真实连接测试通过。
- Spring Boot 运行后，应用和数据库健康状态均为 `UP`。
- 宿主机 `127.0.0.1:8080` 端口映射可用。

下一个独立业务任务才是 `POST /api/notes`，并通过 Controller → Service → Mapper → PostgreSQL 完整走通。

## 本机运行数据位置

Docker Desktop 正式启动后，以下位置属于本机运行数据，不提交到 Git：

| 位置 | 用途 |
| --- | --- |
| `/Applications/Docker.app` | 桌面应用和随附 Docker CLI |
| `~/Library/Containers/com.docker.docker/Data` | Docker Desktop 虚拟机、Engine、套接字和日志数据 |
| `~/Library/Group Containers/group.com.docker` | Docker Desktop 用户级配置和登录数据 |
| `~/.docker` | Docker CLI 配置；当前机器还留有旧的 OrbStack 上下文，正式验证时需选择 Docker Desktop 上下文 |

