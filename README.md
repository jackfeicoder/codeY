# CodeY

**在终端里阅读代码、修改文件并运行测试的 Java 编程 Agent。**

CodeY 通过兼容 OpenAI Chat Completions 的接口接入模型。你可以让它追踪一次方法调用、修复失败的测试，或先审阅一份多步骤计划，再决定是否执行。会话和任务进度保存在本机，中断后可回到原会话继续。

[快速开始](#快速开始) · [使用示例](#使用示例) · [工作原理](#工作原理) · [模块参考](docs/reference.md) · [配置说明](docs/architecture.md#configuration)

## 快速开始

### 下载发行版

从 [GitHub Releases](https://github.com/jackfeicoder/codeY/releases/latest) 下载对应平台的便携包，解压后保留整个目录。便携包包含 Java 运行时。已安装 Java 17+ 的用户也可以直接下载通用 JAR。

| 平台 | 启动命令（在解压目录执行） |
| --- | --- |
| Windows x64 | `.\codey\codey.exe --version` |
| Linux x64 | `./codey/bin/codey --version` |
| macOS Apple Silicon | `./codey.app/Contents/MacOS/codey --version` |
| 通用 JAR | `java -jar codey-0.1.0.jar --version` |

Windows x64 也可以下载并检查 [安装脚本](install.ps1)，在 PowerShell 中运行以下命令。

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/jackfeicoder/codeY/v0.1.0/install.ps1 -OutFile install.ps1
.\install.ps1
```

脚本校验 ZIP 的 SHA-256，将 CodeY 安装到用户目录并更新用户 PATH。重新打开终端后用 `codey --version` 检查。脚本默认将配置放在 `~/.codey/.env`，已有 `CODEY_CONFIG_DIR` 时请检查该目录的配置。

### 从源码构建（可选）

需要 **JDK 17+**、**Maven 3.9+** 和一个支持工具调用的 Chat Completions 服务。使用流式响应时，服务还需支持 SSE。

```sh
git clone https://github.com/jackfeicoder/codeY.git
cd codeY
mvn package
```

### 配置模型

在 `CODEY_CONFIG_DIR` 指定的目录（默认使用启动目录）创建 `.env`。下面用 `gateway` 作为本地配置名称，请将服务地址、密钥和模型 ID 换成服务商提供的值。已有配置时只需补充缺少的字段。

```dotenv
CODEY_PROFILE_NAMES=gateway
CODEY_ACTIVE_PROFILE=gateway
CODEY_PROFILE_GATEWAY_BASE_URL=https://api.example.com/v1
CODEY_PROFILE_GATEWAY_API_KEY=YOUR_API_KEY
CODEY_PROFILE_GATEWAY_MODEL=YOUR_MODEL_ID
```

- 基础地址不含 `/chat/completions`。同名系统环境变量优先于 `.env`。
- 多模型、免认证本地服务和搜索服务配置见 [`.env.example`](.env.example)。
- 要启用基于模型窗口的预算检查和自动压缩，请参考 [`models.example.json`](models.example.json) 创建 `models.json`，将 `profile` 和 `modelId` 与上面的配置对应，并填写模型实际支持的窗口大小。

### 检查配置并启动

安装脚本用户可执行 `codey --check-config` 和 `codey --chat --workspace .`。便携版使用表中的启动路径并替换参数。以下命令适用于源码构建。第一条只校验本地配置，第二条以当前仓库为工作区开启交互会话。

```sh
java -jar target/codey-0.1.0.jar --check-config
java -jar target/codey-0.1.0.jar --chat --workspace .
```

可以先让 CodeY 分析自己的代码。

```text
从 AgentLoop 开始，追踪一次 read_file 调用。列出经过的类和方法，说明结果如何回到下一轮模型请求。只读代码，不修改文件。
```

要分析其他项目，把 `.` 换成项目目录。直接运行 `java -jar target/codey-0.1.0.jar` 可打开最近会话列表。Windows 用户也可以[配置全局 codey 命令](docs/reference.md#global-cmd)。

> [!IMPORTANT]
> 默认的 `ask` 模式允许普通工作区编辑。请在可信项目中运行，并在执行命令前检查审批内容。CodeY 尚未提供操作系统级沙箱，取消任务不会回滚已写入的文件或已完成的外部操作。

## 使用示例

### 先审阅计划，再实施修改

```text
/plan 给配置加载器补充缺少模型 ID 时的错误提示，并增加对应的单元测试。
```

规划阶段只读调查。输入 `调整` 可以修订方案，输入 `执行` 才会开始实施当前版本。步骤按依赖顺序串行推进，步骤内的独立读取可以并发。计划审批和工具权限分别生效。

### 继续中断的任务

执行期间按 `Ctrl+C` 可取消当前任务。重新进入原会话后，输入 `继续` 续接进度。有多个未完成任务时，用 `/tasks` 查看列表，再用 `/continue 任务ID` 指定任务。

如果文件可能已写入、但执行结果尚未记录，CodeY 会将该调用标记为结果未知，提示模型先核实文件现状，避免直接重复写入。

### 查阅外部文档

给出公开文档的 URL，CodeY 可以通过 [`web_fetch`](docs/reference.md#module-web-fetch) 读取静态网页正文。需要按关键词查找资料时，可按[搜索服务配置](docs/reference.md#module-web-search)启用 `web_search` 并设置服务商密钥。搜索默认关闭。

### 使用扩展

- **Skill** 提供可复用的任务说明和参考资料。在本仓库运行 `/skill code-review 检查当前改动，重点关注异常处理`，即可使用内置的[代码审查示例](.agents/skills/code-review/SKILL.md)。输入 `/skills` 查看可用技能。
- **MCP** 接入外部工具。通过 `/mcp register` 注册本地 stdio 或远程 Streamable HTTP 服务。模型先看到服务简介，需要时通过 `mcp_summon` 发现工具。任务结束后释放连接，保留注册配置。详见 [MCP 配置示例](mcp.example.json)。

## 工作原理

CodeY 使用 ReAct 循环。模型根据任务和已有结果提出工具调用，CodeY 负责校验参数、检查权限、调度执行，并将结果按调用 ID 回填。

```mermaid
flowchart TD
    A[用户任务] --> B[组装上下文并检查预算]
    B --> C[请求模型]
    C --> D{响应校验通过后是否有工具调用}
    D -->|有| E[调度工具并逐项校验参数与权限]
    E --> F[按调用顺序回填结果或错误]
    F --> B
    D -->|无| G[提交会话并显示最终答复]
```

| 模块 | 设计要点 |
| --- | --- |
| [模型接入](docs/architecture.md#streaming) | 统一消息格式，按索引合并 SSE 工具参数分片，完整校验后再调度。 |
| [工具调度](docs/reference.md#module-tool) | 独立本地读取默认最多 4 路并发。遇到写入、执行命令或审批时，先等待前一批读取结束。 |
| [上下文压缩](docs/architecture.md#context-compaction) | 按模型窗口计算预算，保留近期完整对话。较早历史可单次摘要或分块并发摘要，仅重试失败块，全部成功后再合并。 |
| [长期记忆](docs/reference.md#module-memory) | 区分用户和项目作用域，通过 HanLP 分词与 BM25 排序，在预算内选取相关记忆。 |
| [任务恢复](docs/reference.md#module-task) | 通过追加事件日志重建进度，用会话锚点核对提交状态，避免重复追加历史。 |
| [计划执行](docs/reference.md#module-plan) | 校验依赖和循环，按版本记录审批。修订后需重新确认，步骤失败时暂停计划。 |

## 常用命令

| 命令 | 用途 |
| --- | --- |
| `/help` | 查看交互命令 |
| `/new`、`/sessions` | 新建会话或切换历史会话 |
| `/list model`、`/model 供应商 模型ID` | 查看或切换模型 |
| `/context`、`/status` | 查看本地上下文估算、预算和最近一次请求的实际用量 |
| `/compact` | 手动压缩较早的历史，保留本地原始记录 |
| `/permissions ask`、`/permissions auto`、`/permissions full` | 切换工具审批模式 |
| `/plan`、`/tasks` | 查看计划进度或当前会话的任务 |
| `/exit` | 退出 CodeY |

## 数据与权限

- 默认将会话和任务记录写入 `~/.codey/sessions/`。可用 `CODEY_DATA_DIR` 更改数据目录。日志可能包含源代码和工具输出，请妥善保管。
- 模型请求可能包含项目规则、相关记忆、会话历史和工具读取的文件内容。使用远程模型前，请确认这些内容适合发送到对应服务。
- `auto` 使用本地规则判断操作影响，`full` 跳过常规审批。内置文件工具仍受工作区限制，外部命令的访问范围取决于运行进程的系统权限。

## 开发与文档

运行 `mvn verify` 构建并执行验证。阅读源码可从 [CLI 入口](src/main/java/io/github/jackfeicoder/codey/cli/Main.java) 和 [AgentLoop](src/main/java/io/github/jackfeicoder/codey/agent/AgentLoop.java) 开始。

- [模块参考](docs/reference.md) · 组件职责、调用流程与实现边界
- [架构设计](docs/architecture.md#modules) · 模块划分与设计决策
- [权限策略](docs/reference.md#module-policy) · 审批模式与授权范围
- [MCP](docs/reference.md#module-mcp) · [Skill](docs/reference.md#module-skill) · [项目规则](docs/reference.md#module-instruction)
