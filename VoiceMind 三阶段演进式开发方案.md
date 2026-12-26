# VoiceMind 三阶段演进式开发方案

## 1. 项目概述

### 1.1 项目定位

VoiceMind 是一个纯个人使用的 AI 语音备忘录与个人知识管理系统。

项目不仅用于实现个人工具，也用于系统学习 Java 后端开发、Spring 生态、企业级项目架构、中间件、AI 应用开发和未来 Spring Cloud 微服务架构。

### 1.2 核心开发原则

1. 采用三阶段渐进式开发，不一次性引入全部技术。
2. 第一阶段只开发传统 Java 后端业务，不涉及语音和 AI。
3. 第二阶段学习企业级工程化、中间件、异步任务和 Linux 部署。
4. 第三阶段再引入语音识别、LLM、RAG 和 Agent。
5. 采用模块化单体架构，为未来演进 Spring Cloud 做准备。
6. 不强制使用 Spring Modulith，采用国内常见的 Maven 多模块 + DDD 分层组织方式。
7. 本地开发环境统一使用 Linux 容器，屏蔽 macOS、Windows 宿主机差异。
8. 使用 Codex 等 AI 编程工具辅助开发，但必须理解关键技术原理，不能只追求代码生成速度。

# 2. 总体技术架构

## 2.1 技术栈

### 后端

| 技术       | 选型              | 用途               |
| ---------- | ----------------- | ------------------ |
| 开发语言   | Java 21           | 后端开发           |
| 核心框架   | Spring Boot 3.x   | 应用基础框架       |
| Web        | Spring MVC        | REST API           |
| 安全       | Spring Security   | 认证与授权         |
| Token      | JWT               | 无状态身份认证     |
| ORM        | MyBatis-Plus      | 数据访问           |
| 数据库     | PostgreSQL        | 业务数据持久化     |
| 数据库迁移 | Flyway            | 数据库版本管理     |
| 连接池     | HikariCP          | 数据库连接管理     |
| API 文档   | Springdoc OpenAPI | Swagger 接口文档   |
| 构建       | Maven             | 多模块构建         |
| 测试       | JUnit 5 + Mockito | 单元测试与集成测试 |

### 前端

| 技术       | 选型         | 用途               |
| ---------- | ------------ | ------------------ |
| 跨端框架   | React Native | iOS / Android      |
| 语言       | TypeScript   | 前端开发           |
| 状态管理   | Zustand      | 应用状态管理       |
| 本地数据库 | SQLite       | 本地缓存与离线数据 |

前端与后端通过 REST API 通信。第一阶段只需要实现基础笔记管理界面，不开发录音功能。

### 数据库与中间件

| 技术       | 引入阶段 | 用途               |
| ---------- | -------- | ------------------ |
| PostgreSQL | 第一阶段 | 业务数据库         |
| Redis      | 第二阶段 | 缓存与临时状态     |
| RabbitMQ   | 第二阶段 | 异步任务和消息通信 |
| MinIO      | 第二阶段 | 文件和音频对象存储 |
| pgvector   | 第三阶段 | 向量存储和语义检索 |
| Nginx      | 第二阶段 | 反向代理和 HTTPS   |

### AI 技术

| 技术                    | 引入阶段 | 用途             |
| ----------------------- | -------- | ---------------- |
| Spring AI               | 第三阶段 | Java AI 应用开发 |
| DeepSeek / Qwen         | 第三阶段 | 大语言模型       |
| 阿里云 / 火山引擎 ASR   | 第三阶段 | 语音识别         |
| BGE / Qwen Embedding    | 第三阶段 | 文本向量化       |
| PostgreSQL + pgvector   | 第三阶段 | 向量检索         |
| Spring AI Tool Calling  | 第三阶段 | Agent 工具调用   |
| Spring AI Alibaba Graph | 后续扩展 | Agent 工作流     |

# 3. 整体架构设计

采用模块化单体（Modular Monolith）。

当前阶段只有一个 Spring Boot 应用进程，多个业务模块在同一个应用中运行，共享 PostgreSQL 实例。

不提前引入 Spring Cloud、Nacos、Gateway、OpenFeign、Sentinel 等微服务组件。

## 3.1 Maven 多模块结构

```
voicemind/
├── pom.xml
│
├── voicemind-app/
│   └── src/main/java/
│       └── com/voicemind/
│           └── VoiceMindApplication.java
│
├── voicemind-modules/
│   ├── user/
│   ├── note/
│   ├── category/
│   ├── tag/
│   ├── task/
│   ├── recording/       # 第三阶段加入
│   ├── ai/              # 第三阶段加入
│   └── knowledge/       # 第三阶段加入
│
├── voicemind-common/
│   ├── response/
│   ├── exception/
│   ├── enums/
│   ├── constants/
│   └── utils/
│
└── voicemind-infrastructure/
    ├── database/
    ├── redis/           # 第二阶段加入
    ├── mq/              # 第二阶段加入
    ├── storage/         # 第二阶段加入
    └── security/
```

## 3.2 业务模块内部结构

以 Note 模块为例：

```
note/
└── src/main/java/com/voicemind/note/
    ├── controller/
    ├── service/
    ├── service/impl/
    ├── mapper/
    ├── entity/
    ├── dto/
    ├── vo/
    └── enums/
```

基本请求链路：

```
HTTP Request
    ↓
Controller
    ↓
Service
    ↓
Mapper
    ↓
PostgreSQL
```

职责：

- Controller：接收 HTTP 请求、参数绑定、返回响应。
- Service：业务逻辑、事务控制、跨模块协调。
- Mapper：数据库访问。
- Entity：数据库实体。
- DTO：请求和模块间数据传输。
- VO：响应数据结构。

## 3.3 模块边界约束

必须遵守：

1. 一个模块不直接访问其他模块的 Mapper。
2. 一个模块不直接操作其他模块的内部 Entity。
3. 跨模块调用通过公开 Service 接口和 DTO 完成。
4. 每个模块负责自己的业务数据。
5. 不将所有业务逻辑塞进 common。
6. 外部基础设施通过接口隔离，避免业务模块强依赖具体实现。
7. 暂时不引入 Spring Modulith。
8. 可在后续使用 ArchUnit 编写模块依赖架构测试。

# 4. 第一阶段：传统 Java 后端基础

## 4.1 阶段目标

不涉及 AI 和语音，先实现一个完整的个人知识管理系统。

重点是理解 Spring Boot 的运行机制和传统 Java 企业项目的开发方式。

阶段完成后，应具备：

- 用户注册、登录。
- JWT 认证。
- 笔记 CRUD。
- 分类和标签管理。
- 待办事项管理。
- 分页和条件查询。
- 统一异常处理。
- 参数校验。
- 数据库事务。
- API 文档。
- 基础自动化测试。

## 4.2 技术栈

- Java 21
- Spring Boot 3.x
- Spring MVC
- Spring Security
- JWT
- MyBatis-Plus
- PostgreSQL
- Flyway
- HikariCP
- Springdoc OpenAPI
- Maven
- JUnit 5
- Mockito

第一阶段不使用 Redis、RabbitMQ、MinIO、Elasticsearch、Spring Cloud。

## 4.3 业务模块

### User 模块

功能：

- 用户注册。
- 用户登录。
- 密码修改。
- 用户信息查询。
- JWT 生成和验证。
- 当前登录用户获取。

安全要求：

- 使用 BCrypt 加密密码。
- 不保存明文密码。
- JWT 设置合理过期时间。
- 通过 Spring Security Filter Chain 完成认证。
- 使用 SecurityContext 获取当前用户。
- 接口认证与授权分离。

### Note 模块

功能：

- 创建笔记。
- 编辑笔记。
- 删除笔记。
- 笔记详情。
- 笔记列表。
- 分页查询。
- 按类型、分类、标签过滤。
- 软删除。

笔记类型：

- NOTE：普通笔记。
- IDEA：灵感。
- KNOWLEDGE：知识。
- EVENT：事件。

### Category 模块

功能：

- 创建分类。
- 修改分类。
- 删除分类。
- 分类列表。
- 父子级分类。

### Tag 模块

功能：

- 创建标签。
- 编辑标签。
- 删除标签。
- 标签列表。
- 笔记与标签多对多关联。

### Task 模块

功能：

- 创建待办。
- 编辑待办。
- 删除待办。
- 完成待办。
- 设置截止时间。
- 查询待办列表。
- 按状态和时间过滤。

## 4.4 数据库设计

第一阶段至少包含：

### users

- id
- username
- password_hash
- nickname
- created_at
- updated_at

### notes

- id
- title
- content
- type
- category_id
- status
- created_at
- updated_at
- deleted_at

### categories

- id
- name
- parent_id
- created_at
- updated_at

### tags

- id
- name
- created_at

### note_tags

- id
- note_id
- tag_id

### tasks

- id
- note_id
- title
- description
- due_at
- status
- created_at
- updated_at

数据库要求：

- 主键统一使用 UUID 或应用生成的 ID，项目启动时确定一种策略并统一。
- 使用 Flyway 管理所有数据库变更。
- 不允许依赖应用启动时自动建表。
- 为常用查询字段建立索引。
- 对必要的唯一约束和外键进行数据库层面的约束。
- 时间统一使用 UTC 存储，API 明确时区处理规则。

## 4.5 Spring 核心知识学习顺序

1. IoC / DI：理解 Spring Bean 创建与依赖注入。
2. Spring MVC：理解请求映射、参数绑定和响应。
3. 分层架构：Controller、Service、Mapper。
4. MyBatis-Plus：CRUD、条件查询、分页。
5. Spring Validation：请求参数校验。
6. 全局异常处理：统一响应与异常映射。
7. Spring Security：过滤链、认证、授权。
8. JWT：Token 签名和验证。
9. Spring Transaction：事务管理。
10. JUnit / Mockito：单元测试和集成测试。

## 4.6 第一阶段验收标准

- 可以通过 API 注册和登录。
- 未认证用户无法访问受保护接口。
- 可以完成笔记、分类、标签、待办的完整 CRUD。
- 数据能够持久化到 PostgreSQL。
- 支持分页和条件查询。
- 业务异常能够统一返回。
- 关键业务逻辑具有自动化测试。
- Flyway 能够从空数据库初始化完整 Schema。
- 前端能够调用 API 完成基本操作。

# 5. 第二阶段：企业级工程化与中间件

## 5.1 阶段目标

在不改变模块化单体架构的前提下，引入企业项目常见的基础设施。

学习：

- Linux 部署。
- Docker。
- Nginx。
- Redis。
- RabbitMQ。
- MinIO。
- 异步任务。
- 消息可靠性。
- 日志与监控。

## 5.2 技术栈

| 技术                 | 用途       |
| -------------------- | ---------- |
| Docker               | 容器化     |
| Docker Compose       | 多容器编排 |
| Nginx                | 反向代理   |
| Redis                | 缓存       |
| RabbitMQ             | 消息队列   |
| MinIO                | 对象存储   |
| Spring Boot Actuator | 健康检查   |
| Micrometer           | 指标采集   |

## 5.3 实施顺序

### 任务一：Linux 部署和 Docker

- 编写 Spring Boot Dockerfile。
- 编写 Docker Compose。
- 部署 PostgreSQL。
- 部署 Spring Boot。
- 配置环境变量。
- 配置数据持久化卷。
- 配置 Nginx 反向代理。
- 配置 HTTPS。
- 学习容器日志和健康检查。

### 任务二：Redis

实现：

- 用户信息缓存。
- 热门分类缓存。
- 登录辅助状态管理。
- 缓存失效。
- TTL 过期机制。

学习：

- Redis 数据结构。
- String / Hash / Set / ZSet。
- 缓存穿透。
- 缓存击穿。
- 缓存雪崩。
- 缓存一致性。

### 任务三：MinIO

实现笔记附件上传。

流程：

```
App
  ↓
Spring Boot
  ↓
MinIO 上传文件
  ↓
PostgreSQL 保存文件元数据
```

学习：

- 对象存储。
- 文件上传和下载。
- 文件元数据。
- 文件访问权限。
- 预签名 URL。

### 任务四：RabbitMQ

实现笔记异步摘要任务。

暂时使用普通 Java 逻辑模拟摘要生成，不接入 LLM。

流程：

```
用户创建笔记
    ↓
PostgreSQL 保存
    ↓
RabbitMQ 发布消息
    ↓
Consumer 消费
    ↓
执行摘要任务
    ↓
更新数据库
```

学习：

- Producer / Consumer。
- Exchange / Queue / Binding。
- Direct / Topic / Fanout。
- ACK。
- 消息重试。
- 死信队列。
- 幂等消费。
- 消息重复投递。
- 消息丢失。
- 事务与消息一致性。

对需要可靠发布的业务事件，后续可以学习 Transactional Outbox，不要求一开始就完整实现。

### 任务五：日志和监控

- 统一日志格式。
- 请求日志。
- 异常日志。
- 任务执行日志。
- Spring Boot Actuator。
- 健康检查。
- Micrometer 指标。

## 5.4 第二阶段验收标准

- 整个项目可以通过 Docker Compose 启动。
- 能够部署到真实 Linux VPS。
- Nginx 可以正确代理 Spring Boot。
- Redis 缓存正常工作。
- MinIO 文件上传和下载正常。
- RabbitMQ 能够处理异步任务。
- 具备消息失败重试和幂等处理。
- 能够定位应用异常和中间件故障。
- 现有业务功能不因中间件引入而出现回归问题。

# 6. 第三阶段：语音与 AI 知识管理

## 6.1 阶段目标

在现有传统业务系统上加入语音输入和 AI 自动整理。

核心目标：

用户说出一段话，系统自动识别、理解、分类、拆分，并生成笔记、待办、灵感和知识记录。

## 6.2 新增业务模块

```
voicemind-modules/
├── recording/
├── ai/
└── knowledge/
```

### Recording 模块

职责：

- 录音记录管理。
- 音频文件管理。
- ASR 任务管理。
- 转录文本保存。
- 转录状态查询。

### AI 模块

职责：

- LLM 调用。
- Prompt 管理。
- 结构化输出。
- 内容分类。
- 标签推荐。
- 待办事项提取。
- AI 处理任务管理。
- 模型调用日志。

### Knowledge 模块

职责：

- 文本分块。
- Embedding。
- 向量存储。
- 语义检索。
- 混合检索。
- RAG 问答。
- 知识关联。

## 6.3 语音处理流程

```
React Native 录音
       ↓
上传 MinIO
       ↓
PostgreSQL 保存录音元数据
       ↓
RabbitMQ 发布 AI 处理任务
       ↓
Recording 模块
       ↓
ASR 语音识别
       ↓
获得转录文本
       ↓
Spring AI ChatClient
       ↓
LLM 结构化输出
       ↓
解析 Note / Task / Idea / Event
       ↓
业务校验
       ↓
保存 PostgreSQL
       ↓
Embedding
       ↓
pgvector
       ↓
处理完成
```

## 6.4 AI 技术选型

- Spring AI。
- DeepSeek / Qwen。
- 阿里云 / 火山引擎 ASR。
- BGE / Qwen Embedding。
- PostgreSQL + pgvector。
- RabbitMQ。
- 后续 Spring AI Tool Calling。
- 后续 Spring AI Alibaba Graph。

## 6.5 AI 开发顺序

1. 学习 ChatClient。
2. 学习 PromptTemplate。
3. 实现 LLM API 调用。
4. 实现 Structured Output。
5. 实现 AI 分类和标签提取。
6. 实现待办事项提取。
7. 实现 ASR。
8. 实现完整语音处理流水线。
9. 接入 Embedding。
10. 接入 pgvector。
11. 实现 RAG。
12. 实现 Tool Calling。
13. 后续实现 Agent 工作流。

## 6.6 AI 处理可靠性

AI 处理必须支持独立重试。

建议状态：

```
uploaded
  ↓
transcribing
  ↓
organizing
  ↓
indexing
  ↓
completed

任意阶段失败 → failed
```

要求：

- ASR 失败不影响原始音频。
- LLM 失败不重复执行 ASR。
- Embedding 失败不重复创建笔记。
- AI 处理任务必须支持幂等。
- 保存原始 ASR 文本。
- 保存 AI 整理结果。
- 保存模型名称和 Prompt 版本。
- 记录 Token 使用量、执行耗时和错误信息。
- 日期、时间和提醒解析不确定时必须让用户确认。
- Structured Output 仍需要业务层校验。
- Agent 执行涉及数据修改时需要权限校验和幂等控制。

# 7. 本地开发环境：统一 Linux 容器

这是项目从第一天开始就需要确定的基础。

目标是屏蔽 macOS 和 Windows 的宿主机差异，让开发、编译、测试和运行尽量接近未来 Linux VPS 部署环境。

## 7.1 技术选型

| 工具             | 用途                        |
| ---------------- | --------------------------- |
| Docker Desktop   | macOS / Windows 容器环境    |
| WSL2             | Windows Linux 环境          |
| OrbStack         | macOS Docker 替代方案，可选 |
| VS Code          | Dev Container 开发          |
| Dev Containers   | Linux 开发容器              |
| Docker Compose   | 启动基础设施                |
| IntelliJ IDEA    | Java 开发与调试，可选       |
| DBeaver          | 数据库管理                  |
| Apifox / Postman | API 调试                    |

## 7.2 环境原则

1. 宿主机不要求安装 JDK。
2. 宿主机不要求安装 Maven。
3. Java 编译、测试和运行统一在 Linux 容器中。
4. PostgreSQL、Redis、RabbitMQ、MinIO 使用独立容器。
5. 容器之间通过 Docker Compose 服务名通信。
6. 数据库数据通过 Docker Volume 持久化。
7. 环境配置通过 `.env` 管理。
8. 密码和 API Key 不提交 Git。
9. 生产环境使用独立配置文件和 Secret。
10. 代码和依赖版本统一管理。

## 7.3 目录结构

```
voicemind/
├── .devcontainer/
│   └── devcontainer.json
│
├── docker/
│   ├── Dockerfile.dev
│   └── init/
│
├── docker-compose.yml
├── docker-compose.prod.yml
├── .env.example
├── .gitignore
│
├── voicemind-app/
├── voicemind-modules/
├── voicemind-common/
├── voicemind-infrastructure/
│
├── pom.xml
└── README.md
```

## 7.4 开发环境要求

开发容器建议：

- Ubuntu / Debian。
- JDK 21。
- Maven。
- Git。
- Bash。
- curl。
- 常用调试工具。

PostgreSQL、Redis 等通过 Docker Compose 独立启动。

容器之间通过服务名通信，例如：

```
postgres:5432
redis:6379
rabbitmq:5672
minio:9000
```

不要在容器内使用 localhost 连接其他容器。

注意：容器化环境接近 Linux 用户空间，但不能完全代替真实 Linux 服务器。仍需在 Linux VPS 上进行最终部署验证。

# 8. 未来演进 Spring Cloud

当前三个阶段都不引入 Spring Cloud。

完成模块化单体后，如果未来需要学习微服务，可以按业务边界拆分：

```
当前：

VoiceMind Spring Boot
├── User
├── Note
├── Task
├── Recording
├── AI
└── Knowledge
```

未来：

```
Spring Cloud Alibaba
│
├── Gateway
│
├── User Service
├── Note Service
├── Recording Service
└── AI Service
```

未来技术栈：

- Spring Cloud。
- Spring Cloud Alibaba。
- Nacos。
- Spring Cloud Gateway。
- OpenFeign。
- Sentinel。
- RabbitMQ。
- Micrometer Tracing。
- OpenTelemetry。
- Docker。
- Kubernetes（后续学习）。

架构约束：

- 当前模块之间通过公开接口通信。
- 每个模块拥有自己的业务数据。
- 不直接共享 Mapper 和 Entity。
- 外部服务调用通过适配接口隔离。
- 后续拆分时优先替换模块间调用方式，不大规模重写业务逻辑。
- 版本必须按照 Spring Boot、Spring Cloud、Spring Cloud Alibaba 官方兼容矩阵选择。

# 9. 三阶段开发计划

| 阶段     | 核心内容                                   | 预估时间 |
| -------- | ------------------------------------------ | -------- |
| 第一阶段 | Spring Boot + PostgreSQL + 用户认证 + CRUD | 7–10 天  |
| 第二阶段 | Docker + Linux + Redis + RabbitMQ + MinIO  | 7–12 天  |
| 第三阶段 | RN 录音 + ASR + Spring AI + RAG            | 10–17 天 |

以上是使用 AI 编程辅助后的粗略估算，实际进度根据学习和调试情况调整。

# 10. 给 AI 编程助手的执行要求

你将作为 VoiceMind 项目的技术架构助手和开发助手。

请严格遵守以下要求：

## 10.1 开发原则

1. 严格按照三个阶段实施。
2. 不提前引入后续阶段的组件。
3. 第一阶段不实现语音和 AI。
4. 不提前引入 Spring Cloud。
5. 不强制引入 Spring Modulith。
6. 不为了技术展示而堆砌组件。
7. 所有技术选择必须有实际业务需求作为依据。

## 10.2 教学要求

用户具备 Node.js、TypeScript、React Native、Vue 和一定 Java 开发经验。

讲解 Java 和 Spring 时，可以适当对比 Node.js：

- Spring IoC 与 Node.js 依赖注入。
- Spring MVC 与 Express / NestJS。
- Spring Bean 与应用级对象生命周期。
- Spring Transaction 与数据库事务。
- Spring Security Filter Chain 与 Express Middleware。
- MyBatis-Plus 与 Node.js 数据访问层。

但不要将两者简单等同，应解释底层机制和差异。

## 10.3 代码生成要求

1. 每次只完成一个明确的开发任务。
2. 先解释任务目标和涉及的技术原理。
3. 给出需要新增或修改的文件清单。
4. 生成完整代码，不只提供片段。
5. 说明代码中的关键机制。
6. 提供运行命令。
7. 提供测试方法。
8. 完成后检查是否破坏已有模块边界。
9. 不擅自修改已经确定的技术选型。
10. 不在未确认前大规模重构项目。

## 10.4 版本管理要求

- 使用兼容的 Spring Boot、Java、Spring Security、MyBatis-Plus 版本。
- 不盲目追逐最新版本。
- 使用 Maven BOM 和依赖管理统一版本。
- 版本选择时参考官方兼容矩阵和官方文档。
- 不随意混用不同代际的 Spring 生态依赖。

## 10.5 任务推进方式

每个阶段都必须具有：

- 阶段目标。
- 技术学习内容。
- 开发任务列表。
- 验收标准。
- 测试要求。
- 阶段总结。

完成当前任务后，先汇报结果和待解决问题，不自动进入下一个阶段。

# 11. 当前启动任务

现在不要开始生成全部业务代码。

首先完成第一阶段的开发环境初始化：

1. 检查项目目录和现有文件。
2. 创建 Linux Dev Container。
3. 配置 JDK 21 和 Maven。
4. 配置 PostgreSQL Docker Compose。
5. 创建 Maven 多模块工程。
6. 创建 Spring Boot 启动模块。
7. 验证 Spring Boot 能够启动。
8. 验证容器内可以连接 PostgreSQL。
9. 编写 README，记录开发环境启动和停止方法。

完成后再进入第一个业务开发任务：实现最简单的 `POST /api/notes` 接口，完整走通 Controller → Service → Mapper → PostgreSQL。

**当前只执行环境初始化，不要提前实现用户认证、AI、语音或其他业务模块。**