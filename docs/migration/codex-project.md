# 迁移到 Codex 项目

## 迁移目标

项目的最终开发目录保持为用户指定的普通 workspace：

```text
最终位置：/Users/zhangl/Documents/workspace/VoiceMind
```

目标是让 Codex 引用这个目录，使 VoiceMind 出现在左侧项目列表中，并把当前对话从“未归属项目”移入 VoiceMind 项目。项目源码和下载产物不需要放进 `Documents/Codex/`。

## 迁移范围

迁移的是整个目录，而不是只有普通源码文件。范围包括：

- Maven 多模块工程、Docker 配置、脚本和项目文档；
- 被 `.gitignore` 忽略的 `.env`；
- `.downloads/` 中保留下来的 Docker Desktop 和 7-Zip 下载产物；
- `.tools/` 中的项目内解包工具；
- `.logs/` 中现有的启动日志。

迁移期间项目曾先后放到 `Documents/Codex/VoiceMind` 和 `Documents/Codex/workspace/VoiceMind`。确认目标后，项目已整体移回 `Documents/workspace/VoiceMind`，没有留下重复副本。项目大小约为 2.7 GB，文件数同迁移前一致。

## 项目登记尝试与回退

Codex 的项目列表原本为空。第一次尝试直接向 Codex 内部数据库登记项目前，先将持久化数据库备份到：

```text
.migration-backup/2026-12-26/state_5.before-project.sqlite
.migration-backup/2026-12-26/codex.before-project.sqlite
```

备份目录被 Git 忽略，不会提交应用内部状态。

尝试写入的项目信息为：

| 字段 | 值 |
| --- | --- |
| 项目名称 | VoiceMind |
| Codex 项目 ID | `1bdfd6f0-292f-49a0-9cd2-affc143bf307` |
| 项目根目录 | `/Users/zhangl/Documents/workspace/VoiceMind` |

当前对话 ID 为：

```text
01a2af9e-2ada-7890-817e-a0e6cf69fec0
```

## 对话归属

这次尝试没有成功：Codex 左侧的项目列表仍然为空，官方迁移工具也返回 `The destination project is unavailable`。这说明直接写入内部表没有等同于在 Codex 界面中正常注册项目，不能把这部分视为迁移成功。

为了撤回无效尝试并避免以后手动添加项目时出现重复记录，随后只删除了这次创建的临时项目记录，并把当前对话的项目 ID 恢复为空。对话正文和历史没有被恢复或改写。

以下结果保留：

- 项目文件位于最终路径 `/Users/zhangl/Documents/workspace/VoiceMind`；
- 当前对话的工作目录为新路径；
- 当前对话尚未归属任何项目；
- Codex 内部项目表中没有遗留这次创建的临时项目。

完整数据库备份仍保留在 `.migration-backup/2026-12-26/`，没有用整库覆盖恢复，因此备份后新增的对话消息不会丢失。

## 正确的手动登记步骤

Codex 桌面端没有向外部工具开放“创建项目”的接口，而 Codex 桌面应用本身又被禁止通过自动界面操作。因此，可靠方式是用户在 Codex 界面完成一次登记：

1. 打开左侧 **项目**。
2. 点击 **+ / 添加项目**。
3. 在文件夹选择窗口按 `Command + Shift + G`。
4. 选择 `/Users/zhangl/Documents/workspace/VoiceMind`，或者选择它的上级工作区 `/Users/zhangl/Documents/workspace`。
5. 点击 **打开/添加**。

项目出现在侧栏后，再通过 Codex 的项目接口把当前对话移入该项目。

## 验收

最终验收应同时满足：

- Codex 左侧“项目”下能看到 `VoiceMind`；
- VoiceMind 的项目根目录为 `/Users/zhangl/Documents/workspace/VoiceMind`；
- 当前对话的项目归属为 VoiceMind；
- 当前对话的工作目录为新项目路径；
- 旧路径不再存在；
- 新路径文件数量和迁移前一致。
