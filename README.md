# VoiceMind

[![CI](https://github.com/363383/VoiceMind/actions/workflows/ci.yml/badge.svg)](https://github.com/363383/VoiceMind/actions/workflows/ci.yml)
[![Publish Container Image](https://github.com/363383/VoiceMind/actions/workflows/publish-image.yml/badge.svg)](https://github.com/363383/VoiceMind/actions/workflows/publish-image.yml)

VoiceMind 是一个个人知识管理系统，也是按阶段学习 Java 后端开发的实践项目。

当前仓库完成了第一阶段的环境初始化，不包含业务接口、语音或 AI 功能。

## 当前技术基线

- Java 21
- Maven 多模块工程
- Spring Boot 3.5.16
- PostgreSQL 17
- Linux Dev Container
- Docker Compose
- Spring Boot Actuator
- JUnit 5

## 模块结构

| 目录 | 职责 |
| --- | --- |
| `voicemind-app` | 应用启动入口、Web 配置和应用级装配 |
| `voicemind-modules` | 后续业务模块的聚合目录 |
| `voicemind-infrastructure` | 数据库等外部基础设施适配 |
| `voicemind-common` | 通用且不依赖业务模块的基础能力 |
| `docker` | 本地开发容器镜像 |
| `.devcontainer` | VS Code Dev Containers 配置 |

第一阶段暂时把 JDBC 和 PostgreSQL 驱动放在基础设施模块中，用于验证环境。进入业务开发时再按任务引入 MyBatis-Plus、Flyway 和 Spring Security，不提前堆叠依赖。

## 前置条件

安装并启动 Docker Desktop。本项目不要求宿主机器安装 JDK 或 Maven。

本机安装过程、失败修正、下载来源和文件校验记录在 [开发环境初始化记录](docs/setup/001-environment.md)，安装包清单在 [下载产物清单](docs/setup/downloads.md)。

GitHub Actions 的 CI、镜像发布流程和部署边界见 [GitHub Actions 持续集成与镜像发布](docs/ci-cd/github-actions.md)。

确认 Docker 可用：

```bash
docker version
docker compose version
```

## 启动开发环境

首次启动会构建 Linux 开发镜像并下载 PostgreSQL 镜像：

```bash
docker compose up -d --build
```

`workspace` 是 JDK 21 + Maven 的 Linux 开发容器，`postgres` 是数据库容器。两个容器通过 Compose 服务名通信，应用容器内使用 `postgres:5432`，不使用 `localhost:5432`。

查看状态：

```bash
docker compose ps
```

进入开发容器：

```bash
docker compose exec workspace bash
```

也可以用 VS Code 打开项目，执行 **Dev Containers: Reopen in Container**。VS Code 会复用 `docker-compose.yml` 中的 `workspace` 服务。

## 编译和测试

在项目根目录的宿主机终端执行：

```bash
docker compose exec -T workspace mvn clean verify
```

这里有两个自动化测试：

- `contextLoads` 验证 Spring 容器可以启动。
- `connectsToPostgreSql` 执行 `SELECT 1`，验证应用能通过 HikariCP 连接 PostgreSQL。

## 启动 Spring Boot

先完成编译和测试，再在后台启动打包后的应用：

```bash
docker compose exec -d workspace \
  java -jar voicemind-app/target/voicemind-app-0.1.0-SNAPSHOT.jar
```

该命令在已经运行的 `workspace` 容器内再启动一个 Java 进程，并把输出留在容器日志中。应用启动后，`workspace` 容器会继续存在，不必让命令占用当前终端。

如果不希望后台启动，也可以进入容器后手动运行：

```bash
docker compose exec workspace bash
java -jar voicemind-app/target/voicemind-app-0.1.0-SNAPSHOT.jar
```

在宿主机另一个终端检查应用和数据库状态：

```bash
curl --noproxy '*' http://127.0.0.1:8080/actuator/health
```

预期结果中 `status` 和 `components.db.status` 都是 `UP`。这证明 Spring Boot 已启动，并且健康检查真实访问了 PostgreSQL。

Docker Desktop 的 **Containers** 页面会显示 Compose 项目 `voicemind`，展开后可见 `postgres` 和 `workspace` 两个服务。

当前健康接口显示组件详情是为了方便本地学习；生产部署时需要关闭详细信息，不能把这套配置直接当作生产安全配置。

## 停止和清理

停止容器但保留数据库数据：

```bash
docker compose down
```

删除容器和本地数据库数据卷：

```bash
docker compose down --volumes
```

第二条命令会永久删除当前本地开发数据库中的数据。

## 配置

本地配置位于 `.env`，该文件已加入 `.gitignore`。如需调整端口或数据库账号，可以参考 `.env.example`。

| 变量 | 默认值 | 用途 |
| --- | --- | --- |
| `POSTGRES_DB` | `voicemind` | 数据库名 |
| `POSTGRES_USER` | `voicemind` | 数据库用户 |
| `POSTGRES_PASSWORD` | `voicemind_local_dev` | 本地开发密码 |
| `POSTGRES_PORT` | `5432` | 映射到宿主机的数据库端口 |
| `APP_PORT` | `8080` | 映射到宿主机的应用端口 |

## CI/CD

推送到 `main` 或创建 Pull Request 时，GitHub Actions 会使用 Java 21 和 PostgreSQL 17 执行完整测试。

`main` 的 CI 成功后，会构建根目录 `Dockerfile` 并将生产镜像推送到：

```text
ghcr.io/363383/voicemind
```

当前 CD 发布可部署镜像；自动部署到服务器需要后续提供 VPS 和凭据后再配置。

## 环境验证清单

- [x] `docker version` 能同时显示 Client 和 Server。
- [x] `docker compose ps` 中 PostgreSQL 为 `healthy`。
- [x] 开发容器内 `java -version` 显示 Java 21，`mvn -version` 可用。
- [x] `mvn clean verify` 通过，包括真实数据库连接测试。
- [x] `/actuator/health` 显示应用和数据库均为 `UP`。

只有上述检查全部通过，才进入第一个业务任务 `POST /api/notes`。
