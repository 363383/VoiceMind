# GitHub Actions 持续集成与镜像发布

## 目标

项目远程仓库：

```text
git@github.com:363383/VoiceMind.git
web: https://github.com/363383/VoiceMind
```

自动化目标分为两部分：

1. 每次 `main` 推送和 Pull Request 都执行真实数据库连接测试。
2. `main` 的 CI 成功后构建生产 Spring Boot 镜像，并推送到 GitHub Container Registry。

当前没有 VPS、Kubernetes 集群或部署服务器凭据，因此不会伪造“自动上线”步骤。CD 在这里的交付物是经过验证、可以直接部署的容器镜像；真正部署到 Linux VPS 时，再配置服务器地址、SSH 凭据和部署命令。

## CI：`.github/workflows/ci.yml`

触发条件：

- 推送到 `main`。
- 以 `main` 为目标的 Pull Request。

运行环境：

- Ubuntu runner。
- Temurin Java 21。
- Maven 依赖缓存。
- 独立 `postgres:17-alpine` 服务容器。

实际执行：

```bash
mvn --batch-mode --no-transfer-progress clean verify
```

CI 没有模拟数据库，也没有跳过测试。它通过环境变量让 Spring Boot 连接 runner 上的 PostgreSQL，执行：

- Spring Boot 上下文加载测试；
- HikariCP → PostgreSQL 真实连接测试；
- `SELECT 1` 数据库访问。

测试失败时，Surefire 报告会作为 GitHub Actions artifact 保存 7 天。

## CD：`.github/workflows/publish-image.yml`

触发条件：

- `CI` workflow 在 `main` 上运行成功；
- 手动执行 `workflow_dispatch`。

发布流程：

1. 检出 CI 验证过（或手动指定的）提交。
2. 配置 Docker Buildx。
3. 使用 GitHub Actions 自动提供的 `GITHUB_TOKEN` 登录 GHCR。
4. 使用根目录生产 `Dockerfile` 构建镜像。
5. 推送 `main` 和 `sha-*` 标签。

镜像地址：

```text
ghcr.io/363383/voicemind:main
ghcr.io/363383/voicemind:sha-<提交短哈希>
```

发布流水线只获得：

- `contents: read`：读取仓库源码；
- `packages: write`：推送当前仓库镜像。

不需要在仓库里保存 Docker 密码或个人访问令牌。

## 生产 Dockerfile

根目录 `Dockerfile` 使用两阶段构建：

1. Maven + JDK 21 容器中打包 Spring Boot fat jar。
2. JRE 21 运行镜像中复制 fat jar，并以非 root 用户 `voicemind` 启动。

生产镜像启动命令是：

```text
java -XX:MaxRAMPercentage=75.0 -jar /app/voicemind-app.jar
```

它不会运行开发容器中的 `sleep infinity`。

部署时必须提供：

```text
SPRING_DATASOURCE_URL
SPRING_DATASOURCE_USERNAME
SPRING_DATASOURCE_PASSWORD
```

## 首次推送后的验收

1. 打开 GitHub 仓库的 **Actions**。
2. 确认 `CI` workflow 在最新 `main` 提交上为绿色。
3. 确认为该 CI 触发的 `Publish Container Image` 也成功。
4. 打开仓库关联的 Packages，确认出现 `voicemind`。
5. 用 `sha-*` 标签对应到具体提交。

如果 CI 失败，不应发布新镜像；`workflow_run` 的成功条件会阻止发布任务执行。

## 推送前本地验证

在推送到 GitHub 前，已在 Docker Desktop 的 `desktop-linux` 引擎完成以下检查：

- 两个 workflow YAML 都能被本地 YAML 解析器读取。
- `docker compose config --quiet` 通过，原开发环境配置没有回归。
- `docker build --tag voicemind:ci-local .` 成功，Dockerfile 中的 Maven/JDK 21 构建阶段输出 `BUILD SUCCESS`。
- `.dockerignore` 把构建上下文控制为约 66 KB，没有上传本地下载包和运行数据。
- 使用 `voicemind:ci-local` 启动临时生产容器，端口映射为 `18080:8080`。
- 临时生产容器通过 `host.docker.internal:5432` 连接本机 PostgreSQL，健康接口返回应用与 PostgreSQL 均为 `UP`。
- 验证后停止并自动移除了临时容器，没有影响 `voicemind` Compose 环境。

## 2026-12-26 首次云端运行

首次推送提交：

```text
38c94990c9890f1cb37c82e06db7b9164831e000
```

### CI

- Run ID：`51871343397`
- Job ID：`160369032539`
- 触发事件：`push`
- 分支：`main`
- 最终状态：`completed / success`
- `Compile and run tests`：成功
- 运行页面：<https://github.com/363383/VoiceMind/actions/runs/51871343397>

### 镜像发布

- Run ID：`51871437135`
- Job ID：`160369340204`
- 触发事件：`workflow_run`
- 分支：`main`
- 最终状态：`completed / success`
- `Build and push image`：成功
- 运行页面：<https://github.com/363383/VoiceMind/actions/runs/51871437135>

### GHCR 验收

匿名读取以下 manifest 成功：

```bash
docker manifest inspect ghcr.io/363383/voicemind:main
```

返回 OCI image index，其中 `linux/amd64` 镜像的 manifest digest 为：

```text
sha256:579bdff91aef9b6f7ad626c289ba158fe502ef7a110f6be7b8d97467406fa891
```

当前 GHCR 发布目标为 `linux/amd64`。本地 Apple Silicon 上的生产镜像构建验证为 arm64；后续如果需要在 ARM64 Linux 服务器直接部署，再在发布 workflow 中增加 `linux/arm64` 平台和 QEMU 构建步骤。
