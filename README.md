# robot_interfaces

半人形拆码垛机器人的**跨域公共契约**。本仓库是五个业务域之间通信的可编译事实源。

`contract/endpoints.yaml` 是 endpoint、类型、提供方、消费方、QoS 与关键约束的
唯一注册表；IDL 是 wire schema。`contract/interface-table.md` 和五份分域视图均由
注册表生成并由 CI 校验，不再依赖其他仓库中的手工接口总表。

`producer` 字段表示 endpoint 提供方：Topic 的 Publisher，或
Service / Action 的 Server。

## AI 辅助接口变更

使用 AI 新增、修改或删除公共接口时，必须遵循
[`docs/robot_interfaces_ai_change_playbook.md`](docs/robot_interfaces_ai_change_playbook.md)。
根目录 [`AGENTS.md`](AGENTS.md) 要求代理在任务开始和 commit、push、创建 PR 前重新检查
该规约，并在完成后主动提示评审、发布、下游 SHA 升级和联调等下一步操作。

## 只收域间接口

四条收录判据，**全部满足**才收：

1. 提供方与消费方跨越 RT-Control / Perception / Motion / Navigation / Autonomy 的域边界
   （Gateway 是部署边界，不计入业务域）
2. 在接口总表中有 ID（`G` / `P` / `N` / `M` / `R-IN` / `R-OUT`）
3. ROS 标准类型无法直接表达（`/rt/base/cmd_vel` 用 `geometry_msgs/Twist`、
   `/joint_states` 用 `sensor_msgs/JointState`，这类不收）
4. 有明确的单位、坐标系、时效和成功语义

反向即退出条件：**不在总表中的类型不得留在本仓库**。域内接口由各域自持，
例如 RT-Control 的 `/plc/io_state`、`/rt/enable`、`/rt/disable` 和 `/rt/reset_fault` 归 `robot_driver` 的
`rt_control_interfaces`。后三个服务保留名称，但类型迁移为 `rt_control_interfaces/srv/RtEnable`，操作台和服务端必须同窗更新。

## 包结构

IDL 按 endpoint **提供方所属域**唯一归档，包名即责任边界：

| 归属 | 包 | 内容 | 对应 ID |
| --- | --- | --- | --- |
| Autonomy | `robot_autonomy_interfaces` | 外部任务入口与终态 | G-01 |
| Perception | `robot_perception_interfaces` | 箱墙计划、精定位、障碍点云 | P-01～03 |
| Navigation | `robot_navigation_interfaces` | 导航、定位状态、地标与掉箱粗定位 | N-01、N-05、N-10～N-17、N-IF-16 |
| Motion | `robot_motion_interfaces` | 分阶段运动、抓取、放箱、终止与 Rolling 目标 | M-08、M-09、M-10、M-IF-* |
| RT-Control | `robot_rt_control_interfaces` | 泵阀、IO、执行器动作、保护、模块状态与 Rolling | R-IN-03～27、R-OUT-05～34 |
| 五域共享 | `robot_system_interfaces` | 就绪心跳、统一错误载荷 | P-04、M-06、N-06、R-OUT-09 |
| 五域共享 | `robot_interfaces_qos` | 命名 QoS 剖面（C++ / Python） | 全部命名剖面 |
| Motion 使用 | `robot_interfaces_rolling_client` | Rolling 发送端 C++ 客户端，不含 IDL | M-09、R-OUT-07 |

消费域直接依赖提供方的包，**不在自己包内复制 IDL**。例如
`LocalizationStatus` 由 Navigation 发布，因此只在
`robot_navigation_interfaces` 定义；Autonomy 依赖该包消费它。

ROS 标准类型不会为了目录对称而包装一层。`/rt/base/cmd_vel`、`/odom`、
`/joint_states` 等 endpoint 只在注册表和分域视图中出现。

一个仓库多个包：`source-lock.yaml` 锁单个 SHA 即一次原子升级，同时各域只
`<depend>` 用得到的包，避免一个字段变更触发全量重编。

依赖方向：`autonomy` 依赖 `system`；`perception` 依赖 `system`；
`navigation`、`rt_control` 依赖 `system`；`motion` 依赖 `system`、`perception`、
`rt_control`。依赖无环，只表示 schema 引用，不替代 endpoint 运行方向。
`robot_interfaces_rolling_client` 依赖 `motion`、`rt_control` 和 `robot_interfaces_qos`，
任何接口包都不依赖它。

全身 Rolling 联调分支使用 `/rt/rolling/{upper,base,whole_body}`。Motion 与 Navigation 可以分别持有 UPPER 和 BASE，WHOLE_BODY 必须原子取得；同一资源只能有一个 writer。不能把旧 FJT 或模式切换服务当作全身控制器的授权入口。独立控制器与整机控制器的区别、持权交接、安装回执、联动停车与回滚见[联调契约](contract/swerve-trajectory.md)。这不是正式发布版本，请勿与旧话题、旧消息混跑。

## V3 轴合同与兼容边界

研华整机的 FJT/Rolling 使用 `contract/endpoints.yaml` 中的 `axis_sets.v3_dual_arm_updown`：
`right_joint1..7` 后接 `left_joint1..7`（rad、rad/s），最后是 `updown`（m、m/s）。
Rolling 每个点都必须包含全部 15 轴，不能把旧 14 轴数组直接重放。切换与回滚见[研华接口整合说明](docs/advantech-field-release.md)。

本轮迁移的是 RT 接口。G-01、P-01/P-02、M-08 仍保留旧消费者的 wire schema；N-17 的同名服务已迁入导航包，
已标为 `legacy_only`；这不是它们已适配 V3 的承诺。旧固定25箱/15序列/0.74m、Turn阶段、
双六轴及旧真空编排不适用于新的V3任务。对应Motion/Perception/Autonomy流程仍须由其
责任域按跨域Spec迁移；不能把保留的旧类型用于控制本PR的V3机器人。

## 分域视图

各部门只需读自己域的视图：

- [RT-Control](contract/views/rt_control.md)
- [Perception](contract/views/perception.md)
- [Navigation](contract/views/navigation.md)（[旧包迁移清单](docs/navigation-package-migration.md)）
- [Motion](contract/views/motion.md)
- [Autonomy](contract/views/autonomy.md)

每份视图分别列出“本域提供”与“本域消费”，这里才是查看完整运行依赖的入口。

这些文件由 `tools/gen_domain_views.py` 从 `endpoints.yaml` **生成**，不要手工编辑 ——
CI 校验其与契约一致，因此不可能出现"分域文档与权威契约不一致"的漂移。
语义约束、成功判定、重试规则和错误码只在权威契约里定义，视图不重复。

接口总表同样是生成的：`contract/interface-table.md`。`robot_system` 的
`cross-domain-interfaces.md` 第 5 节已改为指向这里，只保留不可机器化的语义规则。

> 桌面上人工维护的《拆垛机器人五域接口规范》已退役，被本目录取代。

## 改接口的流程

1. **判定类型**。新增字段/常量为非破坏性；删除或重命名字段、改类型、单位、
   坐标系、终态语义、错误语义、包名为破坏性。
2. **破坏性变更先开 design issue**，说明原因、影响域、迁移方案、发布顺序，
   经接口所有者与全部消费域评审。没有消费者迁移和原子发布方案不得合并。
3. **同批更新** IDL、`contract/endpoints.yaml`、`contract/CHANGELOG.md`
   和接口总表。
4. **在 CHANGELOG 的 `[Unreleased]` 追加条目**，四要素齐备：接口、原因、
   提出人、影响域。原因必须写触发变更的具体问题，不接受"优化""完善"。
5. 合并后打 tag，各域更新 `source-lock.yaml` 的 SHA。

> ROS 2 类型不匹配是**静默失败**：两侧节点都正常启动、日志无报错，但数据
> 完全不通。破坏性变更必须原子发布。

## 本地校验

```bash
python3 tools/contract_gate.py        # endpoints.yaml 与 IDL 双向闭合
python3 tools/error_code_gate.py      # 错误码 DREE 编码规则
python3 tools/changelog_gate.py       # CHANGELOG 格式与四要素
python3 tools/gen_domain_views.py --master-table contract/interface-table.md
                                      # 重新生成分域视图与接口总表（--check 只校验）
python3 -m unittest discover -s tools/tests -p 'test_*.py'
colcon build                          # 全部包可编译
```

`contract_gate.py` 拦四类漂移：注册表点名的类型不存在、仓库里有类型但无
endpoint 引用、文件存在但漏写进 `CMakeLists.txt`、自定义 endpoint 类型不在
提供方所属域包中（`robot_system_interfaces` 共享基础类型除外）。
