## [Unreleased] - RT-Control operator service ownership

### 破坏性：RT-Control 外部使能服务移入域内接口包

- **接口**：`/rt/enable`、`/rt/disable`、`/rt/reset_fault` 的 `RtEnable` 类型从 `robot_rt_control_interfaces/srv/RtEnable` 移到 RT-Control 域内包 `rt_control_interfaces/srv/RtEnable`。
- **原因**：三个服务只有 RT-Control 提供方和操作台外部消费者，未跨越业务域边界。
- **提出人**：@kkozia188（RT-Control）。
- **影响域**：robot_driver 的服务端、robot_operator_web 客户端和依赖这些服务的操作脚本必须同一发布窗口切换。旧类型与新类型全名不同，混用时服务无法匹配。

# 接口变更日志

本文是 `robot_interfaces` 全部公共接口变更的唯一记录。任何触及
`robot_*_interfaces/**` 或 `contract/endpoints.yaml` 的 PR 都必须在本文
追加条目，由 `tools/changelog_gate.py` 在 CI 强制校验。

## 条目格式

每次发布一个 `## [版本] - 日期` 小节，其下每条变更用四级要素记录：

```markdown
### <类型>：<一句话说明>

- **接口**：受影响的 endpoint ID 与类型全名
- **原因**：为什么必须改。写触发变更的具体问题或需求，不写"优化""完善"
- **提出人**：@GitHub 用户名（域名）
- **影响域**：需要同批升级的域，或 `无`
```

`<类型>` 取 `新增` / `非破坏性` / `破坏性` 之一：

| 类型 | 判定 | 发布要求 |
| --- | --- | --- |
| `新增` | 新增 endpoint、msg/srv/action 文件或常量 | 同批更新 `endpoints.yaml` 与接口总表 |
| `非破坏性` | 已有类型新增字段、新增错误码 | PR 列出全部生产者与消费者，通知受影响域负责人 |
| `破坏性` | 删除或重命名字段、改类型/单位/坐标系/终态语义/错误语义、改包名 | 先开 design issue，经接口所有者与全部消费域评审，随统一 package 原子发布。**没有消费者迁移和原子发布方案不得合并** |

三条硬性要求：

1. **原因必须可追溯到具体问题**。"为了扩展性"不是原因；"Twist 无 header 导致 RT-Control
   无法用消息年龄做看门狗判据"是原因。
2. **提出人是人，不是仓库或域**。需要一个能回答"当初为什么这么定"的具体人。
3. **破坏性变更必须写清不原子升级的后果**。ROS 2 类型不匹配是静默失败，
   两侧节点都正常起、日志无报错，但数据完全不通。

---

## [Unreleased] - Advantech field integration

### 非破坏性：换电增加空载演示字段

- **接口**：M-IF-12 `/motion/battery_exchange`，`robot_motion_interfaces/action/BatteryExchange` 的 Goal 末尾新增 `bool demo`，默认 `false`，语义与原来相同。Result、Feedback 布局不变。
- **原因**：现场空载演示原先走 Motion 未登记的 `/motion/battery_exchange_demo`，并靠固定的 `group_id` 识别，两个入口重复且契约里查不到。合并为同一接口，由字段区分。
- **提出人**：@231055558（Motion）。
- **影响域**：Motion、Autonomy、监控台使用同一 SHA 同时重新构建。Autonomy V2.0.0 尚未接入本接口，接入时 `demo` 保持默认值。新旧混用时 Goal 布局不同，任务无法正确解析，且 ROS 2 Humble 不会主动报错。

### 新增：登记 Motion 对外运行参数

- **接口**：M-IF-13 `/alfa_curobo_motion/get_parameters`，`rcl_interfaces/srv/GetParameters`，公开 `coordination_mode`、`arm_transport_mode`、`vacuum_policy`、`execution_mode`、`conveyor_mode`。
- **原因**：Autonomy 已在读取这五个参数决定任务路由和自检，但契约没有登记，Motion 改名或改取值会让 Autonomy 失效；同时 Motion 另有几十个内部调试参数，需要写明不属于公共接口。
- **提出人**：@231055558（Motion）。
- **影响域**：无需升级，现有行为不变。

### 新增：登记音效事件

- **接口**：M-IF-14 `/sound/event`，`std_msgs/msg/String`（JSON）。
- **原因**：原先音效由 Motion 进程附带，其他部门无法使用。音效拆成独立服务后，各域都可以按名称播放声音。
- **提出人**：@231055558（Motion）。
- **影响域**：无强制升级。Motion 与音效服务同时切换，Motion 停用原内部话题 `/motion/sound/*`。

### 破坏性：换电的两个外部电池位置改由任务下发

- **接口**：M-IF-12 `/motion/battery_exchange`，`robot_motion_interfaces/action/BatteryExchange` 的 Goal 新增必填的 `empty_battery_place_target`、`full_battery_pick_target`（`geometry_msgs/PoseStamped`）；Autonomy 成为消费者。Result、Feedback 布局不变。
- **原因**：原先换下电池的放置位和满电电池的拾取位写死在 Motion，底盘停车位置稍有变化就对不上；换电改为由 Autonomy 下发的任务，按停稳后的实际位置给出。
- **提出人**：@231055558（Motion）。
- **影响域**：Motion、Autonomy 与监控台必须使用同一 SHA 同时升级。新旧混用时类型布局不同，任务无法正确解析。回滚时三方同时恢复旧 SHA。

### 新增：现场运控换电接口

- **接口**：M-IF-12 `/motion/battery_exchange`，`robot_motion_interfaces/action/BatteryExchange`。
- **原因**：研华运控现场已提供左侧换电流程，需要固化为统一公共接口。
- **提出人**：@231055558（Motion）。
- **影响域**：Motion 与直接调用方，使用整机接口候选 SHA 同步升级。

### 破坏性：研华 Rolling 运行接口统一为 15 轴

- **接口**：M-09、R-IN-02、R-IN-22、R-OUT-07 使用含 `updown` 的 15 轴数组和现场停车保护状态。
- **原因**：研华当前运控实际加载的 `interfaces-motion-rolling15` 已使用 15 轴，电控加载 `STOP_POSITION_GUARD`。
- **提出人**：@kkozia188（RT-Control）。
- **影响域**：Motion、RT-Control、Autonomy 及所有 Rolling 发送方，必须同步重编并使用同一 SHA。

## [Unreleased]

### 新增：地标导航预备、按会话放行和静止转舵

- **接口**：N-18 `/navigation/prepare_and_navigate`（`robot_navigation_interfaces/action/PrepareAndNavigate`），N-19 `/navigation/prepare_and_navigate/resume`（`robot_navigation_interfaces/srv/ResumeNavigation`），R-IN-28 `/rt/base/prepare_steering`（`robot_rt_control_interfaces/srv/PrepareSteering`）。
- **原因**：Autonomy 需要提前请求一次地标规划并等待放行，预备期间车体须保持静止，现有速度接口无法单独指令舵角。
- **提出人**：@kkozia188（Autonomy）。
- **影响域**：Navigation、Autonomy 和 RT-Control 同一接口版本联编和联调。原 N-01 保持不变。回滚时先取消预备任务并确认停稳，三方恢复原配套版本并仅使用 N-01。

### 非破坏性：底盘 Rolling 相位固定 ROS/steady 首批锚点

- **接口**：N-08 `/rt/base/trajectory/command`、R-OUT-33 `/rt/base/trajectory/state`、R-OUT-33C `/rt/base/trajectory/configuration` 的时间和相位语义，消息布局不变。
- **原因**：控制器每拍用 ROS 时间偏移和漂移检测推进 TRACK，相对时钟校正会让已安装轨迹跳相位或触发无必要停车。改为首笔有效 REPLACE 固定一次 ROS/steady 映射，之后由 steady_clock 推进，保持已有反馈时间戳和停车保护。
- **提出人**：@kkozia188（RT-Control）
- **影响域**：RT-Control、Navigation、Gazebo 和回放消费者必须同步采用新相位语义。导航使用 R-OUT-33 的 `phase_s` 和 `active_sequence` 重建当前执行点，不得用 `snapshot_time` 反推相位。消息布局未变，但旧实现与新实现不能在同一运行窗口混用。`clock_jump_tolerance_s` 仅用于新 REPLACE 的双提前量一致性检查，STOP 不受影响。

### 破坏性：舵轮未来时间轴按实时安装版本替换（ELECTRI-295）

- **接口**：N-08 `/rt/base/trajectory/command` 的 `robot_navigation_interfaces/msg/SwerveTrajectoryCommand` 用 `base_revision` 替换 `base_active_sequence`。R-OUT-33 `/rt/base/trajectory/state` 的 `robot_rt_control_interfaces/msg/SwerveTrajectoryStateV2` 增加 `timeline_revision`、安装回执及容量和时域拒因，移除 P0 五个恒零字段和 VALIDATING/ACTIVATED 常量。R-OUT-33C 不变。
- **原因**：当前执行者、最新时间轴版本和接续前驱可为三个不同序号；等待激活会阻塞后续更新。[设计 #431](https://github.com/SevenovaHangzhou/robot_driver/issues/431)。
- **提出人**：@kkozia188（RT-Control，原入口升级，离线候选）。
- **影响域**：Navigation、RT-Control 和 Gazebo/回放工具须同窗升级并重编相同 SHA；旧布局可能导致命令和 STOP 不通或错误解释。必须先停稳停用再切换，失败同步恢复 P0 接口 6cef8778 及旧实现，不得混跑。

### 非破坏性：底盘动态反馈统一为 100 Hz，明确待生效取消回执

- **接口**：R-OUT-02、R-OUT-33 从 50 Hz 提升到 R-OUT-32 的 100 Hz；沿用 RESULT_CANCELED 和现有原因码，消息布局和 QoS 不变。
- **原因**：避免候选取消后仍显示等待激活，统一底盘采样时刻并缩短回执等待时间（ELECTRI-281）。
- **提出人**：@kkozia188（RT-Control）
- **影响域**：RT-Control、Navigation、Perception、Autonomy 同步版本并核对订阅负载；融合 /odom 不变。回滚时同步恢复旧版本。

### 破坏性：舵轮 P0 下发分段包络并移除命令 valid_until

- **接口**：N-08 `SwerveTrajectoryCommand` 删除 `valid_until`、新增 `limits_version`；`SwerveTrajectorySegment` 新增 38-double `SwerveSegmentBounds`。R-OUT-33 `SwerveTrajectoryStateV2` 与 R-OUT-33C 配置快照新增 `limits_version`，V2 新增拒绝详情和原因常量，已有常量值保持不变。trajectory 模式不再发布 R-OUT-31/31C，R-OUT-32 保留。
- **原因**：导航已经对最终请求验证完整区间包络；P0 电控按自身限值复核包络并同步准入，采用单映像实时执行、ROS 整数交接相位及 steady 停车计时，取消独立授权期限与时钟误差上界。已有待生效轨迹拒绝新 REPLACE；HOLDING 按参考舵角衔接，停稳只在准入检查。决策见 [ELECTRI-281](https://linear.app/sevenova/issue/ELECTRI-281) / [robot_driver#406](https://github.com/SevenovaHangzhou/robot_driver/issues/406)。
- **提出人**：@kkozia188（RT-Control，负责人兼接口负责人在执行会话批准 P0 方案）。
- **影响域**：Navigation、RT-Control 及轨迹测试/Gazebo 消费者须统一接口 SHA 和协调库源码锁，重编消息和 typesupport 后同窗升级。嵌套字段和命令布局改变，不同步会导致 ROS 类型不匹配、话题不通，不能只更新一端。部署前停稳、失能/停用；失败时两端共同恢复 C0 基线 `250a91b` 与对应旧实现/配置。V2 的旧期限、inflight 和误差上界字段在 P0 保留为零，不恢复其旧机制。当前未发布、未部署，详见 `contract/swerve-trajectory.md`。

### 非破坏性：区分抓后观测停止收帧与头部停稳

- **接口**：P-IF-08 `/perception/update_wall_map`（`robot_perception_interfaces/action/UpdateWallMap`）反馈末尾新增 `bool sampling_closed`。P-IF-14 `/perception/finish_wall_observation`（`robot_perception_interfaces/srv/FinishWallObservation`）仅补充时序说明，服务字段及成功条件不变。
- **原因**：原 `capture_complete` 需等待头部停稳并释放资源，持箱转向无法区分停止收帧与头部收尾。为等待停稳而提前结束采样会缩短可用采样窗口。
- **提出人**：@kkozia188（Autonomy）
- **影响域**：Perception 在封存输入后立即反馈，Autonomy 仅在本次外部采集的 Goal 和操作编号匹配时使用。Action 反馈线格式改变，两域须同步到同一接口提交并重新构建，不混跑。

### 新增：掉箱精识别一次处理全部候选区域

- **接口**：P-IF-06 `RecoveryObservation.matched_candidate_ids` 为 `string[]`。
- **原因**：同一实测箱可匹配多个粗候选区域，分批识别可能重复计箱。
- **提出人**：@kkozia188（Autonomy）
- **影响域**：视觉与 Autonomy 同窗重编和部署。每个实测箱仅一条观测，区域覆盖状态独立返回。

### 非破坏性：运控状态增加当前阶段和剩余时间估计

- **接口**：M-IF-05 `/motion/state` 的 `ManipulationState` 末尾依次增加 `current_stage`、`estimated_remaining_s`、`remaining_time_valid`、`remaining_time_source`。
- **原因**：Autonomy 需要在抓取结束前安排视觉更新，原分臂阶段无法给出距离持箱位还有多久，也无法区分估计无效与剩余零秒。
- **提出人**：@231055558（Motion）
- **影响域**：Motion、Autonomy、监控中继和外部调试客户端。M-IF-04/09/10 的反馈和结果、M-IF-06 的响应也嵌套此消息。各端须锁定同一接口 SHA，同窗重编、切换或回滚；进度估计不改变动作终态和运动许可。

### 破坏性：Rolling 改为含升降的 15 轴，RT-Control 执行中本地刹停

- **接口**：M-09 `/rt/arms/rolling/target_batch`（`robot_motion_interfaces/msg/RollingJointPoint` 的 `positions`、`velocities` 由 `float64[14]` 改为 `float64[15]`，轴序 `axis_sets.v3_dual_arm_updown`：right_joint1..7、left_joint1..7、updown）；R-OUT-07 `/rt/arms/rolling/state`（`RollingJointControlState` 新增 `STOP_POSITION_GUARD=7`；`NOT_STOPPABLE` 保留常量值，RT-Control 不再产生）。M-09 准入不再按“任一点起能否停住”拒绝。
- **原因**：研华整机运控按双臂加升降一起规划 Rolling，14 轴数组无法携带升降；按批次接收时推算停车可行性会把现场可执行的轨迹整批拒绝（NOT_STOPPABLE），改为 RT 每拍检查下一拍停点是否越出位置余量并就地刹停。研华 2026-12-10 起按本契约（现场候选 rolling-local-stop-pr4-20261210）运行，Home→相机位回放与现场 Rolling 测试通过（用户确认）。
- **提出人**：@kkozia188（RT-Control）
- **影响域**：Motion（生产者，必须改发 15 轴）、RT-Control（消费者）；台架 `robot_interfaces_rolling_client` 发送方同改。数组长度变化改变类型哈希：未同 SHA 升级时 ROS 2 两侧都能起、无报错，但 Rolling 话题完全不通，机械臂不执行 Rolling。须同一窗口把 Motion、RT-Control 锁到包含本改动的 SHA；回滚时双方一起退回上一 SHA。

### 新增：掉箱观测支持独立箱面位姿

- **接口**：P-IF-06 `RecognizeDroppedBoxes.Result.observations[]` 的 `RecoveryObservation` 增加 `face_center_pose`、`face_center_pose_valid`、`face_frame_box_dimensions_m` 和 `face_frame_box_dimensions_valid`。面轴三边为米制整箱边长，沿法向的厚度用于侧躺箱回收。
- **原因**：单面观测可确定吸盘接触位置和方向，但箱体中心可能未知。两项有效性独立表达。
- **提出人**：@kkozia188（Autonomy）
- **影响域**：视觉和 Autonomy 锁同一接口 SHA 同窗重编并重启。嵌套消息布局改变，须协同切换或回滚。

### 破坏性：轨迹配置按激活发布

- **接口**：R-OUT-33 使用 SwerveTrajectoryStateV2，新增 R-OUT-33C SwerveTrajectoryConfigurationSnapshot。
- **原因**：固定几何与限值此前随每帧 50 Hz 状态传输。可靠保留最近一次配置，支持晚启动订阅，消费者核对会话与配置标识后使用。
- **提出人**：@ppp（现场导航需求）。
- **影响域**：RT-Control、Navigation 和轨迹测试工具同步升级或回滚；原状态类型的订阅者无法接收新版状态。

### 新增：四舵轮轨迹命令、执行状态与独立制动能力集成候选

- **接口**：N-08 `/rt/base/trajectory/command`（`robot_navigation_interfaces/msg/SwerveTrajectoryCommand`）、R-OUT-33 `/rt/base/trajectory/state`（`robot_rt_control_interfaces/msg/SwerveTrajectoryState`），以及成员 `robot_system_interfaces/msg/SwerveTrajectorySegment`、`robot_rt_control_interfaces/msg/SwerveTrajectoryConfiguration`；N-04 与 N-08 按控制器配置互斥。
- **原因**：导航需下发包含停车储备的共同轨迹，由实机独立准入和按时执行；12-07 交接发现旧接口副本缺能力字段、五字段顺序不同、普通 TRACK 与 STOP 上限口径混用。本分支从 main 集成已实现的轨迹接口，普通运动按普通限值，STOP 储备按独立制动限值，实测关节健康不受旧速度接口 ready 关闭影响。
- **提出人**：@kkozia188（RT-Control，用户 2026-12-08 要求独立接口分支；Navigation 负责其消费者适配）。
- **影响域**：Navigation、RT-Control；Gazebo 为测试消费者。四份轨迹消息的字段类型、顺序、常量和模块索引保持 `d9bdf9de22de281fc44f5a324e94095500d56f61`，仅修正文档/注释；不得采用另一份工作树的字段重排。新分支不表示正式发布，两端须统一最终完整 SHA 并重编生成消息和 typesupport。与 main 新增类型必须整体升级；与旧轨迹候选不因字段相同而免除源版本核对。先停稳、失能/停用再原子升级或回滚，不能只替换导航二进制。驱动行为基线 `21805c76a37bdf206f06d82ffb346939841fd9b1`；本分支未合并、未部署，评审/发布/实机验收另行进行。


### 破坏性：N-01 公共成功终态以 Nav2 成功为准

- **接口**：N-01 `/navigation/navigate_to_pose`，`robot_navigation_interfaces/action/NavigateToPoseTask`。IDL 不变。
- **原因**：现有导航适配器在 Nav2 返回 `SUCCEEDED` 后直接返回成功，没有独立的定位、误差和实际停稳复核，与原契约不符。项目负责人 2026-11-25 决定本阶段按适配器现状定义成功，导航和 Autonomy 都不补停稳复核。
- **提出人**：@Carbine-P（Navigation，修改人 Codex）。
- **影响域**：Navigation、Autonomy。成功仅证明 Nav2 报告成功，不额外承诺公共层已验证物理停稳；位姿及误差为观测数据。取消仍要求实际停止，无法确认则失败。
  本地设计决策由本次用户请求给定。部署前由两域负责人确认消费口径、在同一窗口升级到包含本改动的统一接口 SHA，并运行成功与取消 smoke test。
  未同步时，Autonomy 可能把新的 SUCCEEDED 误解为独立停稳证明。回滚时恢复接口 SHA `76082540f9642c1c7e7b86e16f9b7902ce93da64`，并部署满足旧成功判据的导航实现，不能只回滚契约文本。
  当前仅本地修改，未执行评审、发布或部署。
### 新增：伴侣模式一次完成抓取、协同转身、放箱和收回

- **接口**：M-IF-11 /motion/pick_and_place，robot_motion_interfaces/action/PickAndPlace。Motion 也消费 R-OUT-29 的逐轮状态。
- **原因**：Autonomy 需要一次请求即可等待分臂放置结果和底盘交还，并在单侧掉箱后核对成功放置的箱号。
- **提出人**：@231055558（Motion）。
- **影响域**：Motion、Autonomy，底盘交接涉及 Navigation、RT-Control。部署伴侣模式时各域使用同一接口版本。

### 破坏性：双臂 FJT 改为含升降的 15 轴，准入限值改为现场加载的逐轴表

- **接口**：R-IN-02 `/rt/arms/follow_joint_trajectory`、R-IN-22 `/rt/arms/joint_trajectory` 的轴集合与 `constraint`；
  新增 `axis_sets.v3_dual_arm_updown`（right_joint1..7、left_joint1..7、updown）。wire 类型不变。
  M-09 Rolling 仍是 `v3_dual_arm` 14 轴，R-IN-02L/R、R-IN-22L/R 不变。
- **原因**：契约写的是双臂 14 轴、30°/s、60°/s²，与现场不符。研华工控机 2026-11-25 运行的 RT-Control
  （`runtime/generated/advantech_full-real/controllers.yaml` 的 `arms_jtc`）加载 15 个关节（含 `updown`），
  逐轴上限为 75/100.2/180 °/s 和 373/498.4/895.3 °/s²，updown 0.1666 m/s、0.4 m/s²；运控按含 `updown` 的
  15 轴下发，加速度按该表的 95% 规划（joint1～3 为 354°/s²）。按契约的 60°/s² 判断，运控的轨迹不合格。
  本次以现场 RT-Control 加载值与运控一致的取值为准。
- **提出人**：@231055558（motion）、@kkozia188（autonomy）
- **影响域**：Motion、RT-Control。只发 14 轴的发送方会被 `allow_partial_joints_goal=false` 拒绝，必须补上 `updown`
  （不动时填当前位置）。按旧限值规划的轨迹仍然合格，无需重新规划。数值来自现场部署的生成配置，
  RT-Control 修改 robot_description 或控制器参数时须同步更新本条。

### 破坏性：撤回未部署的 PR24 布局，恢复已发布导航 v1 消费协议

- **接口**：N-07、R-OUT-30、R-OUT-31、R-OUT-31C、R-OUT-32；标准消息类型不变。
  execution_state 改正为原有 27+4×16=91：ROS时间索引1、序号2、模块Id、整体平移分支、
  逐轮Holding及生效Gate/Release/FlipHysteresis。ready=1要求91项有限、status为1/2/3、
  ROS年龄≤100ms、未来≤10ms；active用可靠Q_CONTROL匹配现有可靠订阅。
  JointState舵速为真实硬件值或至少两帧新鲜实际角度观测，无效为NaN，不补假0。
  当前hw_canopen无设备序号/时间戳时，允许1kHz观察4ms SYNC的严格接收年龄下降并重建
  单调主机接收时间；重复不差分，连续性歧义/复位清历史，至少两帧后才有效，不能声称设备采样时间。
  execution Angle为电机实测归一化控制轴角，Error为goal减安全限幅电机角的goal.error_rad；
  JointState转向角/速另来自外编码器与接收观测，不混淆两条来源或以一条补另一条无效值。
- **原因**：PR24同名v1/91却重排为31+4×15，现有导航解析失败；固定NaN舵速使停稳永远失败，
  并遗漏预测恢复状态。用户明确确认没有运行中的其他消费者采用PR24，批准作为未部署无效
  契约撤回，保持已有导航v3.0.4和仿真v.1.0不变，故保留v1/91身份。
  纠正决策见 [robot_driver#339](https://github.com/SevenovaHangzhou/robot_driver/issues/339)，
  原设计见 [#334](https://github.com/SevenovaHangzhou/robot_driver/issues/334)。
- **提出人**：@kkozia（rt_control / navigation）
- **影响域**：RT-Control、Navigation、Autonomy。接口纠正PR先发布，driver PR336锁定纠正SHA，
  与已发布消费者做真实解析/停稳集成及逐步预测回放后再审议部署。禁止混合两种91项发布者，
  否则同类型DDS可连接但字段错位导致拒绝或错误状态恢复。若发现旧错误布局消费者，停止发布
  并另议独立协议身份。回滚撤销本适配，恢复批准的适配前组合，不回到PR24错误布局；不回退
  main上无关用户变更或独立Navigation域。硬件/模型/标定/映射以本方为准，附件映射仅示例。
  详见 [兼容与回滚](navigation-execution-v1.md#compatibility-and-release)。

### 破坏性：运控终止与复位拆成两步，回 Home 空载准入归 Autonomy

- **接口**：M-IF-06 `/motion/terminate_task`（`robot_motion_interfaces/srv/TerminateTask`）响应改为
  `accepted`、`stopped`、`stop_confirmation_valid`、`final_state`、`context`、`error`，只停止并确认停稳，
  不再清任务记录；新增 M-IF-07 `/motion/reset_task`（`srv/ResetTask`）清理已结束任务的上下文。
  M-IF-04 `/motion/move_to_posture` 不再按压力拒绝，空载判断由调用方在发 Goal 前完成。
- **原因**：现场运控（`interfaces_motiondev@29775c1`，研华工控机 `releases/90235ae8`）已按两步实现：
  终止必须匹配活动任务的 `attempt_id`，停稳证据与“已受理”分开返回，清记录要等 RT 终态确认。
  中央 `main` 的一步式 `terminated` 与现场字段布局不同，Autonomy 按 `main` 编译后调用不通。
  回 Home 前的空载判断需要操作员确认和泵阀回读，这些只有 Autonomy 掌握。
- **提出人**：@231055558（motion）、@kkozia188（autonomy）
- **影响域**：Motion、Autonomy 同批升级。`TerminateTask` 字段布局改变，新旧混跑时调用失败或解析错位。
  Autonomy 重置流程改为：有活动任务才终止，确认 `stopped && stop_confirmation_valid` 后调用复位；
  空闲且无旧上下文时两步都跳过。运控任一 Action 失败或被取消后拒绝新 Goal，Autonomy 在动作未成功后自动调用复位。
  回滚时两域一起回到 `7e409ab`。取代 #21。

### 非破坏性：抓取请求携带后续组与箱墙快照，运控结果增加警告

- **接口**：M-IF-02 `action/PickAndCarry` Goal 增加 `next[]`、`wall_map`，Result/Feedback 增加 `warnings[]`、
  `next_plan_states`、`next_plan_errors`，Result 增加 `used_precomputed_plan`；M-IF-03 `action/PlaceCarriedBoxes`、
  M-IF-04 `action/MoveToPosture` 的 Result/Feedback 与 M-IF-05 `msg/ManipulationState` 增加 `warnings[]`；
  `robot_system_interfaces/msg/ErrorCode` 增加 `MOTION_WALL_MAP_OVERLAP=3141`、`MOTION_WALL_MAP_UNAVAILABLE=3142`。
  `robot_motion_interfaces` 新增对 `robot_perception_interfaces` 的依赖（`WallMap`）。
- **原因**：视觉箱墙快照只有 Autonomy 能取，原 Goal 只有快照引用，运控拿不到快照内容建碰撞场景；
  运控利用上一组执行时间预规划下一组；压力未达标等不阻断执行的情况需要与任务级 `error` 分开上报。
- **提出人**：@231055558（motion）
- **影响域**：Motion、Autonomy，以及直接发送抓取 Goal 的视觉联调台。已有类型增加字段，
  各方须锁同一 SHA 重新编译；混跑时 Action 无法匹配。`next[]` 中的组只预规划，执行必须另发 Goal。

### 新增：历史末端位姿查询与两个调试到位接口

- **接口**：M-IF-08 `/motion/get_end_effector_pose_at_time`（`srv/GetEndEffectorPoseAtTime`）、
  M-IF-09 `/motion/move_joints`（`action/MoveJoints`）、M-IF-10 `/motion/move_tcp`（`action/MoveDualTcp`）；
  R-OUT-09 `/rt/readiness` 的消费方增加 motion。
- **原因**：三个接口现场运控已提供并被视觉联调台使用，中央仓库没有登记；运控实际订阅 `/rt/readiness`
  作为执行前准入，注册表只写了 Autonomy。
- **提出人**：@231055558（motion）
- **影响域**：无（新增独立类型；R-OUT-09 类型与 QoS 不变）。M-IF-09/10 不做碰撞检测，仅供调试和人工操作。

### 破坏性：导航公共类型从运控包迁入独立导航包

- **接口**：N-01、N-05、N-10～N-17、N-IF-16 的自定义类型从 `robot_motion_interfaces` 迁至 `robot_navigation_interfaces`，涵盖 2 个 Action、7 个 Service 和 4 个消息。注册表增加 `navigation` 域，N-04、N-06、P-NAV-01、P-NAV-02 随导航提供方归档，沿用原标准或共享类型。
- **原因**：导航和运控分别交付服务端。联调各方开始固定依赖之前，按实际提供方确定导航公共类型的唯一位置。
- **提出人**：@kkozia188（autonomy）
- **影响域**：导航服务端、Autonomy、视觉、外部地标工具和仪表盘需同步切换依赖与导入。ROS 名称和业务字段保持原约定，类型全名改变，混跑时同名端点无法匹配。各方在同一窗口重新编译并切换，回滚时一起恢复到 `c7d53ac`。详见[导航包迁移](../docs/navigation-package-migration.md)。

### 新增：导航末端旋转租约与固定 91 字段执行反馈

- **接口**：N-07 `/rt/base/terminal_rotation_request`、R-OUT-30
  `/rt/base/terminal_rotation_active` 使用 `std_msgs/msg/Bool`；R-OUT-31
  `/rt/base/execution_state` 及用户指定的同快照兼容出口 R-OUT-31C
  `/rt_control/chassis/execution_state` 使用 `std_msgs/msg/Float64MultiArray`；
  R-OUT-32 `/rt_control/chassis/joint_states` 使用 `sensor_msgs/msg/JointState`。
  原PR24曾定义31+4×15=91；该未部署解释现已撤回，由上方纠正条目替代。
  当前权威为 `navigation-execution-v1.md` 的27+4×16布局；执行数组轮速 m/s，
  JointState 轮速 rad/s。请求/active 50 Hz；执行反馈/JointState 100 Hz。
- **原因**：导航需要受控的末端旋转意图与可判读的执行状态，而不能用指令回显冒充实测；
  设计归档于 [robot_driver#334](https://github.com/SevenovaHangzhou/robot_driver/issues/334)。
  当时未取得导航参考源码，采用的自有布局已由上方纠正决策撤回。请求使用 RT 本地单调
  时钟 <=300 ms 租约，失能/故障/生命周期退出/模式离开后清除且必须收到新请求。
- **提出人**：@kkozia（rt_control / motion）
- **影响域**：RT-Control、Navigation、Autonomy，统一接口 SHA 原子升级；标准外部
  类型不新增 IDL 或依赖包装。兼容出口来自同一快照，禁止重复融合。现有 cmd_vel、odom、
  wheel_observations、模型、映射与标定不变。接口评审发布后生产者与消费者同窗升级，联调
  验证后另行授权部署；回滚所有受影响域至各自上一组协同 SHA 并停止使用新出口。
  GitHub-only 追踪由用户明确授权至 Linear 恢复；本地实现不授权提交、推送或部署。

### 破坏性：纠正 Rolling 的三代机双七轴语义与轴身份

- **接口**：M-09 `RollingJointPoint/RollingJointTargetBatch`、R-IN-07
  `OpenRollingJointSession`、R-OUT-07 `RollingJointControlState`；R-IN-02 FJT 同步轴集合。
  `axis_sets.v3_dual_arm` 明确 right_joint1..7 后接 left_joint1..7，全部 rad/rad/s。
- **原因**：ELECTRI-174 自审发现恢复旧 Rolling IDL 时遗漏二代的双六轴＋turn＋updown注释，
  与RT已经使用的双七轴实现冲突。相同长度不能保证相同语义；升降米制值可能被当成关节角。
- **提出人**：@kkozia（rt_control / motion）
- **影响域**：Motion生产完整14轴suffix，RT-Control执行并按V3轴哈希校验。保留字段布局、
  协议1.0及会话机制，V3轴哈希固定为
  `f4c8ff8a32183d1733032494600c9f5d1e7e625673a4ad51556b3ac6c35adee4`；
  不匹配必须拒绝open。旧数组即使类型可通信也会发生轴错位，禁止通过替换hash重放旧轨迹。
  两端锁同一新SHA，停止旧会话后统一升级并重建V3目标；回滚恢复匹配的机器人型号、模型和
  完整控制栈，不将V2内容混入V3。另将G-01/P-01/P-02/M-08/N-17标为旧版兼容，未更改其
  wire字段或声称业务迁移完成。

<!-- 新条目追加到本节。发布时改为 ## [x.y.z] - YYYY-MM-DD 并新建空的 Unreleased -->

### 新增：传感器流 QoS 剖面 Q_SENSOR，相机话题改用它并写明内参分辨率

- **接口**：`robot_interfaces_qos` 新增 `sensor()`（C++ / Python）与命名剖面 `Q_SENSOR`（best-effort、volatile、keep last 1）；P-IF-09、P-IF-10、P-IF-11（`sensor_msgs/msg/CompressedImage`）与 P-IF-12、P-IF-13（`sensor_msgs/msg/CameraInfo`）的 qos 由 `Q_DEFAULT` 改为 `Q_SENSOR`，约束按视觉 2026-11-20《Autonomy 视觉图像订阅接口说明》更新。IDL 不变。
- **原因**：这五个话题登记的 `Q_DEFAULT` 是 Service/Action 的默认可靠传输，而视觉实际以 best-effort 发布；按登记值配置 reliable 订阅会与发布端不匹配、收不到图且不报错。原约束写“内参与图像同一分辨率”，视觉实际是压缩图缩小而内参保留原始尺寸；用户确认按视觉实现，由使用方缩放。标注图有约 2.5 s 关联延迟、未核实时显示 pending，需写明不能当抓取依据。
- **提出人**：@kkozia188（autonomy）
- **影响域**：perception（与现有实现一致）、autonomy 与外部订阅方（订阅改用 `Q_SENSOR`；用内参投影时按尺寸比例缩放）。

### 非破坏性：写明 PickPair.navigation_map_version 是视觉的物理地图身份

- **接口**：M-IF-02 `/motion/pick_and_carry`，成员类型 `robot_motion_interfaces/msg/PickPair` 的 `navigation_map_version`：只改注释与约束，字段不变。
- **原因**：该字段名与导航语义地图的 `map_version` 相近，Autonomy 原先填导航地图版本（如 `real_nav_20261028`），而运控按视觉快照引用校验（`WallMapReference.navigation_map_version`，默认 `physical_map_v1`），两者不等会使每个抓取请求以版本不一致被拒。用户 2026-11-24 确认统一填视觉快照里的身份。
- **提出人**：@kkozia188（autonomy）
- **影响域**：autonomy（改填视觉快照身份）、motion（按快照引用校验，与其 11-24 对接说明一致）。

### 新增：抓后更新由 Autonomy 决定采样结束，视觉给出采样结束信号

- **接口**：新增 P-IF-14 `/perception/finish_wall_observation`（`robot_perception_interfaces/srv/FinishWallObservation`）；P-IF-08 `UpdateWallMap` 的 Feedback 新增 `capture_complete`、`valid_frames`，约束改为单视角、Autonomy 计时并可提前结束采样。该 Action 为本分支新增、尚未发布。
- **原因**：抓后更新先采样（约 1.6 s）再离线处理（约 4～6 s）。采样期间底盘不能转，处理期间可以；原接口没有“采样已结束”信号，Autonomy 只能等整个 Result 再转向，每轮多等 4～6 s。取消只能放弃整次更新，无法“采到这里为止、照常处理”。用户确认：运控抓取返回后保持运输姿态，Autonomy 发起更新，从进入 CAPTURING 起计 2 s，视觉先凑够帧就自行结束，否则 Autonomy 调用结束服务，采样停止后立即下发转身。
- **提出人**：@kkozia188（autonomy）
- **影响域**：perception（实现结束服务与 Feedback 字段；抓后观察改为单视角）、autonomy（按采样结束转向）。Feedback 字段变化改变 UpdateWallMap 类型哈希，两侧须同批升级。

### 破坏性：箱子快照增加独立的面心、顶心位姿，明确抓后更新与转向、掉箱识别的时序

- **接口**：`robot_perception_interfaces/msg/WallBox` 新增 `face_center_pose`、`face_center_pose_valid`、`top_center_pose`、`top_center_pose_valid`，影响 P-IF-03 `/perception/get_wall_map`、P-IF-04 `/perception/wall_map`、P-IF-08 `/perception/update_wall_map`；`WallMapReference.navigation_map_version` 注明承载视觉部署配置的 map 坐标身份。约束更新：P-IF-01 缺失轴可用同 SKU 共识补先验；P-IF-03 首次搜索完成以 readiness 判断、重启恢复后需重新观测；P-IF-06 与更新互斥、等在途更新结束；P-IF-08 抓后更新填成功持箱 ID、采集结束前不转向；P-04 三条 readiness 名称。该分支尚未发布。
- **原因**：视觉 11 月 16 日 V0.4 接口说明及其本地补丁（基于 2a6f509）。正面可可靠定位时常缺箱深，只传体心会丢失可抓位置；抓后更新需要转头并在每个视角采至少 8 帧、跨度至少 1 秒，底盘转向中采集未验收；更新、首次搜索和掉箱识别共用头部和相机，忙时拒绝不排队。把视觉的本地扩展并入中央分支，所有消费方同批升级。
- **提出人**：@kkozia188（autonomy，合入视觉域本地补丁）
- **影响域**：perception（按本分支最新提交重新编译，替换本地补丁）、autonomy（侧吸用面心、顶吸用顶心生成 TCP；抓后更新填成功持箱 ID；等首次搜索与在途更新）。WallBox 字段变化改变类型哈希，未同批升级时消费方收不到快照且两侧都不报错。

### 非破坏性：SKU 目录允许未知轴填 0，写明默认容差和观测中拒绝

- **接口**：P-IF-01 `/perception/set_sku_catalog`（`robot_perception_interfaces/srv/SetSkuCatalog`，成员类型 `SkuSpec`）：约束由“三轴均为有限正数”改为“至少两个轴为有限正数，未知轴填 0”；写明 `dimension_tolerance_known=false` 时默认容差 0.04 m、观测进行中拒绝设置、目录不含数量。IDL 字段不变，只改注释。
- **原因**：视觉 11 月 16 日的 V0.4 接口说明按“至少两轴已知”实现：箱深常常看不到，若要求三轴全正，要么拒绝目录，要么只能填一个猜测的深度，从而丢失可靠的面心。按视觉的实现统一约束。
- **提出人**：@kkozia188（autonomy）
- **影响域**：perception（与现有实现一致，无需改动）、autonomy（按新约束填写目录）。

### 新增：运控独立终止任务接口，统一运控 Action 的取消语义

- **接口**：新增 M-IF-06 `/motion/terminate_task`（`robot_motion_interfaces/srv/TerminateTask`）。修改 M-IF-02 `/motion/pick_and_carry`、M-IF-03 `/motion/place_carried_boxes`、M-IF-04 `/motion/move_to_posture` 的约束：取消时手臂原地停下并确认停稳，以 CANCELED 返回，不松阀、不回 Home；M-IF-04 不再负责清除旧任务记录。IDL 字段除新增文件外不变，三者均为本分支新增、尚未发布。
- **原因**：联调重置需要先让运控彻底停下并忘掉上一次任务。原方案让 `move_to_posture` 成功后顺带清掉旧任务记录，但抓取中途失败、手臂停在半路时，回 Home 之前运控仍记着旧任务，可能拒绝回 Home，形成死锁；重置也需要一个不依赖“哪个 Action 正在跑”的统一停止入口。掉箱时 Autonomy 会取消在途的运控 Action，取消后的手臂行为必须确定，恢复流程才能接着放箱和回 Home。运控已同意新增 `/motion/terminate_task` 并沿用发布包已有的 `/motion/move_to_posture`。
- **提出人**：@kkozia188（autonomy）
- **影响域**：motion（实现 TerminateTask 服务；三个 Action 的取消按上述语义执行）、autonomy（重置流程第一步调用 TerminateTask；掉箱时取消在途 Action）。

### 新增：掉箱检测请求带上掉箱前时刻

- **接口**：N-IF-16 `/navigation/detect_dropped_boxes`（`robot_motion_interfaces/action/DetectDroppedBoxes`）：Goal 去掉占位字段 `unused`，新增 `builtin_interfaces/Time reference_stamp`、`bool reference_valid`。该 Action 由本分支新增、尚未发布，对 main 而言仍是新增。
- **原因**：导航需要掉箱之前的点云作为基准帧，才能把新落地的箱子和原有地面物体区分开。原 Goal 不带时间，导航只能拿请求到达时的数据，而 Autonomy 原来要等当前步骤结束、再等操作员确认才发检测，掉箱时刻早已滚出导航的历史窗口。现改为 Autonomy 判定掉箱后立即取消在途动作并发起检测，同时用电控压力历史给出掉箱前时刻。
- **提出人**：@kkozia188（autonomy）
- **影响域**：navigation（按 `reference_stamp` 取基准帧，保留至少 5 s 历史；`reference_valid=false` 时照常检测）、autonomy（生产 Goal）。rt_control 的压力消息头须为采样时刻，而非发布或接收时刻。

### 新增：回 Home 接口与相机压缩图像，供联调操作页重置和显示

- **接口**：M-IF-04 `/motion/move_to_posture`（`robot_motion_interfaces/action/MoveToPosture`）；P-IF-09、P-IF-10、P-IF-11 三个 `sensor_msgs/msg/CompressedImage` 话题（头部彩色图、胸部彩色图、头部标注图）；P-IF-12、P-IF-13 两个 `sensor_msgs/msg/CameraInfo` 话题。
- **原因**：联调中故障后要让机器人回到确定的起点再继续：人工取走箱子、手臂回 Home、车回抓货位、重新观测。运控私有包里已有回 Home 的 Action，但不在本仓库，且抓取中途失败后会因内部仍记着持箱而拒绝回 Home 和下一次抓取。操作页还要常驻显示头部和胸部视野；视觉现有图像话题是未压缩的，跨机传输占用带宽过大。
- **提出人**：@kkozia188（autonomy）
- **影响域**：motion（迁入 `MoveToPosture`；回 Home 按实际压力判断空载，成功后清掉旧任务记录）、perception（新增三个压缩图像话题并默认开启胸部相机；相机坐标系进入 TF）。autonomy 是新消费者。

### 非破坏性：允许 Autonomy 在重置和人工操作时开关阀，允许人工停泵

- **接口**：R-IN-05L `/rt/vacuum/left_valve/set_enabled`、R-IN-05R `/rt/vacuum/right_valve/set_enabled` 的消费方增加 autonomy，并从禁止通信边中移除这两条；R-IN-04 `/rt/vacuum/pump/set_enabled` 的约束补充人工停泵。IDL 字段不变。
- **原因**：抓取中途失败时运控不会自动关阀，而原约定只有运控能调阀、且阀未释放时不允许停泵，重置流程因此无法把泵和阀恢复到初始状态。联调时操作员还需要在操作页上直接开关泵和左右阀来人工卸箱。
- **提出人**：@kkozia188（autonomy）
- **影响域**：rt_control（阀服务接受 autonomy 的调用；`reason` 为 `manual` 的停泵不做原有准入检查）。motion 的正常抓放调用不受影响。人工停泵时箱子会松脱，由操作员保证箱子已有人扶住。

### 新增：V0.4 卸箱流程的抓放、全局箱子快照与掉箱检测接口

- **接口**：
  - Motion：M-IF-02 `/motion/pick_and_carry`（`PickAndCarry`）、M-IF-03 `/motion/place_carried_boxes`（`PlaceCarriedBoxes`）、M-IF-05 `/motion/state`（`ManipulationState`）；成员类型 `PickTarget`、`PickPair`、`ArmExecutionState`、`ArmTaskResult`。
  - Navigation：N-IF-16 `/navigation/detect_dropped_boxes`（`robot_motion_interfaces/action/DetectDroppedBoxes`）；成员类型 `DroppedBoxCandidate`。
  - Perception：P-IF-01 `/perception/set_sku_catalog`（`SetSkuCatalog`）、P-IF-03 `/perception/get_wall_map`（`GetWallMap`）、P-IF-08 `/perception/update_wall_map`（`UpdateWallMap`）、P-IF-06 `/perception/recognize_dropped_boxes`（`RecognizeDroppedBoxes`）、P-IF-04 `/perception/wall_map`（`WallMap`）、P-IF-05 `/perception/wall_map_status`（`WallMapStatus`）；成员类型 `SkuSpec`、`SkuCatalog`、`WallMapReference`、`WallBox`、`RecoveryObservation`、`SearchRegionResult`。
  - 共享：`robot_system_interfaces/msg/OperationContext`。
- **原因**：2026-11-11 至 11-13 盘点发现运控的抓放接口只在私有包 `alfa_motion_v03` 里、视觉的箱墙接口只在 NX 的本地副本里、导航的掉箱检测只有内部 Trigger 服务，三者都不在本仓库，Autonomy 无法用同一套类型编译和调用。本条把用户确认的 V0.4 流程所需接口登记进来，作为四域联调的同一份类型。
- **提出人**：@kkozia188（autonomy）
- **影响域**：motion（从 `alfa_motion_v03` 迁到 `robot_motion_interfaces`；`ErrorInfo`、`OperationContext` 改用共享类型；`ArmExecutionState` 去掉载荷判断字段，持箱判断归 Autonomy；`PickTarget` 去掉 `source_face_id`；`PickPair` 去掉 `wall_scene_id`）、perception（相对 NX 本地候选：快照引用去掉 task、scene 和 SpatialContext；`WallBox`、`RecoveryObservation` 去掉 `faces`；`WallMap` 去掉单面墙几何；`SkuCatalog` 去掉 `task_id`；掉箱搜索用 `detection_goal_id` 取代 `drop_event`）、navigation（新增 Action 的服务端）、autonomy（新消费者）。各域按本分支同一 SHA 编译后联调；旧的 P-01、P-02、M-08、G-01 保持不变。本条未包含 R-IN-02 改为含 `arm_carriage` 的 15 轴，该项涉及 rt_control 的轴集合与 Rolling 轴哈希，由 rt_control 另行提交。

### 非破坏性：N-01 导航成功必须确认实际停稳

- **接口**：N-01 `/navigation/navigate_to_pose`（`NavigateToPoseTask`），IDL 字段不变，只补充终态约束。
- **原因**：Autonomy 在导航成功后立即用当前 TF 换算 base_link 下的 TCP 并下发抓取。现有适配器的成功路径沿用 Nav2 结果，车可能仍在减速，TCP 会带着底盘位移误差发给 Motion。
- **提出人**：@kkozia188（autonomy）
- **影响域**：motion（Navigation 在成功路径加入停稳确认和定位有效检查；同 XY 目标原地旋转）。autonomy 依赖该语义，不再自行等待里程计。

### 新增：底盘逐轮观测 `/rt/base/wheel_observations`

- **接口**：R-OUT-29 `/rt/base/wheel_observations`（`robot_rt_control_interfaces/msg/WheelObservationArray`）；成员类型 `WheelObservation`、`WheelFeedbackChannel`。不修改任何既有 IDL 或 endpoint。
- **原因**：导航部门《逐轮观测融合：驱动输出接口口径 v0.1》（NAV-144 三源融合里程计）要求逐轮融合。现有 R-OUT-02 只有融合后的底盘速度与位姿，丢失各轮的转角来源、采样时间与连续性；R-OUT-03 不含外置编码器、没有逐通道时间与有效性，且舵轮控制器未激活（失能或轮子轨迹模式）时没有任何底盘观测。
- **提出人**：@kkozia188（rt_control）
- **影响域**：rt_control 新增发布（robot_driver 后续 PR）；autonomy 新增可选订阅，无需同批升级。时间来源沿用 `ObservationMeta.TIME_SOURCE_*`，不新建枚举；噪声与时间误差属标定制品，不逐帧发布。

### 非破坏性：注明 RT-Control 操作网页是底盘速度与 Rolling 批次的台架替代发送方

- **接口**：N-04 `/rt/base/cmd_vel`（`geometry_msgs/msg/Twist`）、M-09 `/rt/arms/rolling/target_batch`（`RollingJointTargetBatch`）的 `constraint`；不修改任何 IDL、QoS 或生产/消费域。
- **原因**：ELECTRI-209 把 RT-Control 操作网页拆成独立仓库 `robot_operator_web`。网页在台架上发布底盘速度并经 Rolling 客户端发批次，而注册表只写了 Motion 一个发送方；拆分后这条事实需要写在唯一注册表里，避免被当成未授权的第二 writer。
- **提出人**：@kkozia188（rt_control）
- **影响域**：无。网页仍属 rt_control 域，与 Motion 互斥发送的规则不变，生产者和消费者无需升级。

### 新增：底盘 CSV/CSP 运行时切换与底盘轮子轨迹入口

- **接口**：R-IN-23 `/rt/base/set_control_mode`（`SetJointControlMode`）；R-IN-24 `/rt/base/follow_joint_trajectory`（`control_msgs/action/FollowJointTrajectory`）；R-IN-25 `/rt/base/joint_trajectory`（`trajectory_msgs/msg/JointTrajectory`）；`axis_sets.v3_swerve_wheels`（steer1..4_joint、wheel1..4_joint）；`JointControlMode` 新增 `VELOCITY_READY=4`；N-04 `/rt/base/cmd_vel` 与 R-IN-06 的约束补充模式条件。
- **原因**：用户 2026-11-07 要求保留底盘行走轮 CSV/CSP 运行时切换（来自已关闭的 robot_driver#189），由 Motion 发起切换并在 CSP 下发送轮子位置轨迹；现有契约只有底盘速度入口，没有切换服务和轮子轨迹入口，Motion 无法使用位置模式。
- **提出人**：@kkozia188（rt_control）
- **影响域**：motion 新增可选调用，无需同批升级；不调用时底盘行为不变（使能后默认 VELOCITY_READY）。rt_control 提供服务与轮子轨迹控制器（robot_driver 后续 PR）。准入限值与底盘导航同一组（转向 35°/s、35°/s²；行走轮轮面 2 m/s、2 m/s²）。

### 新增：Rolling 发送端 C++ 客户端 `robot_interfaces_rolling_client`

- **接口**：M-09 `RollingJointTargetBatch` 的发送与 R-OUT-07 `RollingJointControlState` 的跟随；不新增、不修改任何 IDL 或 endpoint。
- **原因**：2026-11-06 台架测试中，发送端在命令连接建立前就发批，开头批次丢失，又把“已接受、等待开始”误判为未启动而中止。连接等待、首批确认、epoch/sequence 管理和结束判断集中在一个库中，只依据契约写明的状态，避免每个发送端各自实现并犯同样的错。
- **提出人**：@kkozia188（rt_control）
- **影响域**：motion 可选接入，无需同批升级；接入后随 robot_interfaces 同一 SHA 升级。rt_control 不依赖本包。

### 破坏性：Rolling 显式结束一段轨迹，状态区分等待开始与无轨迹

- **接口**：
  - M-09 `RollingJointTargetBatch` 新增 `bool final`：本段最后一批，末点各轴速度须为 0；最新接受的批次为 final 时不再需要后续批次、不计更新超时，执行到末点后保持。仍可用新批次替换，替换批次非 final 时恢复更新超时。
  - R-OUT-07 `RollingJointControlState` 新增状态 `STARTING=3`（开始一段轨迹的批次已接受，等待其 `replace_from`）；`HOLDING` 改为只表示无轨迹。新增结果码 `FINAL_NOT_AT_REST=10`、停止原因 `STOP_COMPLETED=6`（final 轨迹到达末点，由 RUNNING 直接进入 HOLDING）。
  - R-OUT-07 `stop_reason` 由“本 epoch 最近一次停止原因”改为“当前或最近一段轨迹的停止原因”：开始一段轨迹的批次被接受时清为 `STOP_NONE`。`STOP_UPDATE_TIMEOUT`、`STOP_BUFFER_END` 只在最新接受的批次非 final 时出现；`STOP_BUFFER_END` 注释更正为“缓冲用完”，与是否仍在运动无关。
- **原因**：2026-11-06 台架测试中，协议没有“正常结束”：发送端主动停发后只能以更新超时收尾，与意外断流共用 `STOP_UPDATE_TIMEOUT`；新一段运行时 `stop_reason` 仍显示上一段的超时。首批未送达时控制器从后续批次开始，等待其开始时间期间报 `HOLDING`，测试脚本把“已接受、未开始”误判为未启动并中止。发送端只能依赖契约外的控制器内部行为和时间阈值推断，无法写成可靠的客户端库。
- **提出人**：@kkozia188（rt_control）
- **影响域**：motion 与 rt_control 同批升级，motion 尚未正式使用 Rolling。未同批升级时：两种消息类型都变化，DDS 两端都能启动但收不到对方数据，rolling 不会动。回滚：两端一起回到 79d982d 及其匹配的 robot_driver 控制器。

### 破坏性：精简 Rolling 协议，会话随模式切换，批次用 ROS 时间

- **接口**：
  - 删除 R-IN-07 `/rt/arms/rolling/open_session`、R-IN-09 `/rt/arms/rolling/close_session` 及类型 `OpenRollingJointSession`、`CloseRollingJointSession`、`RollingLimitsSource`、`RollingRejectCode`、`RollingServiceResult`、`RollingSessionState`、`RollingStopReason`。
  - M-09 `RollingJointTargetBatch`：只留 `epoch`、`sequence`、`replace_from`（ROS 时间）、`points`；`RollingJointPoint` 时间改为相对 `replace_from` 的 `time_from_start`。
  - R-OUT-07 `RollingJointControlState`：只留 `epoch`、`state`、`last_sequence`、`last_result`、`stop_reason`，状态/结果/停止原因常量内联。
  - R-IN-06 `SetJointControlMode`：请求只留 `target_mode`；响应为 `accepted`、`error`、`mode`。
  - `axis_sets.v3_dual_arm` 删除 `sha256`，门禁不再校验轴集合哈希。
- **原因**：运控是唯一客户端，且与 RT-Control 同机（用户 2026-11-04 代表运控确认）。原协议的协议版本号、4 层 UUID、两阶段关闭、幂等缓存、SHA 轴身份、限值来源三态和约 50 个状态字段，都是为多客户端、跨机器、不可信链路设计的，增加对接与实现负担而不提高安全性。缓冲替换、拼接检查、限值与停车可行性检查、断流刹停保留。
- **提出人**：@kkozia188（rt_control；代表 motion 评审）
- **影响域**：motion 与 rt_control 同批升级。未同批升级时：旧客户端调用 open/close 服务不存在；旧批次消息类型不匹配，DDS 两端都能启动但收不到数据，rolling 不会动；`SetJointControlMode` 请求类型不同，模式切换调用失败。

### 非破坏性：双臂轨迹准入加入加速度上限，首点容差只用于立即执行的点

- **接口**：R-IN-02/02L/02R `FollowJointTrajectory`、R-IN-22/22L/22R `JointTrajectory` 的 `constraint`；wire 类型不变。
- **原因**：2026-11-04 台架流式测试中，0.03 rad/5 ms 的窗口按“1° + 速度上限 × 首点时间”被接受，两侧 joint7 报 0x8400（速度误差超限）急停。只限速度无法拦住速度阶跃；1° 容差加在未来首点上等于允许瞬跳。
- **提出人**：@kkozia188（rt_control）
- **影响域**：motion。RT-Control 起拒绝：不带速度的点、末点速度非 0、超过 30°/s 或 60°/s²（robot_description 双臂上限）的轨迹。Motion 规划与流式下发需同步满足；未满足时目标被拒绝（FJT 返回 INVALID_GOAL，话题整条丢弃），不会执行半条。

### 新增：双臂流式关节轨迹话题 R-IN-22/22L/22R

- **接口**：R-IN-22 `/rt/arms/joint_trajectory`、R-IN-22L `/rt/arms/left/joint_trajectory`、
  R-IN-22R `/rt/arms/right/joint_trajectory`，类型 `trajectory_msgs/msg/JointTrajectory`，QoS `Q_CONTROL`。
- **原因**：遥操作、视觉伺服和在线重规划需要高频替换轨迹；FJT action 每次新目标都要走
  goal 握手，Rolling 会话协议对单客户端、断流保持即可的场景过重。由同一 JTC 的话题入口
  提供，准入规则与 R-IN-02 相同，并按模型 URDF 速度上限拒绝超速轨迹。
- **提出人**：@kkozia188（rt_control）
- **影响域**：Motion 可选用，无需同批升级；R-IN-02 不变。

### 破坏性：RT-Control 跨域接口统一到 `/rt/` 命名，删除未实现接口，拆分真空与电池

- **接口**：
  - 改名（类型不变）：N-04 `/cmd_vel`→`/rt/base/cmd_vel`；M-09→`/rt/arms/rolling/target_batch`；
    R-IN-02→`/rt/arms/follow_joint_trajectory`；R-IN-06→`/rt/arms/set_control_mode`；
    R-IN-07/09→`/rt/arms/rolling/open_session`、`close_session`；R-OUT-07→`/rt/arms/rolling/state`；
    R-IN-12→`/rt/led/set_rgbw`；R-IN-16→`/rt/head/move`；R-OUT-02→`/rt/base/odom`；
    R-OUT-09→`/rt/readiness`；R-OUT-19A–H→`/rt/ultrasonic/channel1..8/range`；
    R-OUT-20→`/rt/sensors/state`；R-OUT-21→`/rt/infrared/state`；R-OUT-22→`/rt/imu/data`；
    R-OUT-23L/R→`/rt/force_torque/{left,right}_wrist/wrench`。
  - 拆分：R-OUT-04 `/battery_state`→R-OUT-04L/R `/rt/battery/{left,right}/state`（BMS 地址 1=左、2=右）；
    R-OUT-05 `/vacuum/state` `VacuumState`→R-OUT-05L/R `/rt/vacuum/{left,right}/pressure`
    `sensor_msgs/FluidPressure`（表压 Pa，负值为真空）；R-IN-05 `/vacuum/valves/set` `SetVacuumValves`
    →R-IN-05L/R `/rt/vacuum/{left,right}_valve/set_enabled`；R-IN-04 改为
    `/rt/vacuum/pump/set_enabled`，泵与两阀共用新 `srv/SetEnabled`。
  - 新增：R-IN-02L/R 单臂 FJT（仅单臂作用域）；R-IN-18/19/20 `/rt/enable`、`/rt/disable`、
    `/rt/reset_fault`（新 `srv/RtEnable`）；R-IN-21 `/rt/run_self_check`（`std_srvs/Trigger`）；
    R-OUT-28 `/rt/capabilities`（`std_msgs/String` JSON）。R-OUT-09 `ready` 语义改为“当前能接收指令”。
  - 删除：R-IN-03 `/control/set_enabled` `SetControlEnabled`；R-IN-13/14 `/pp/{left,right}/move`、
    R-IN-15 `/updown/move` `MoveAxis`；R-IN-17 `/protective_stop/reset` `ResetProtectiveStop`；
    R-OUT-06 `/control/safety_state` `SafetyState`；R-OUT-18 `/vacuum/events` `VacuumStateEvent`；
    R-OUT-24 `/rt_control/modules/state` `ModuleStateArray`；R-OUT-25 `/rt_control/motion/state`；
    R-OUT-26 `/protective_stop/state` `ProtectiveStopState`；R-OUT-27 `/edge/state`；
    成员类型 `OutputState`、`OutputCommandResult`、`VacuumChannelState`、`ModuleState`。
    旧名全部登记到 `removed_endpoints`。
- **原因**：RT-Control 公开接口分散在 `/control`、`/rt_control`、`/vacuum`、根命名空间等多处，
  同一能力的名字与 robot_driver 实际实现不一致（`/whole_body_jtc` 实为 `dual_arm_jtc`，使能实为
  `/rt/enable|disable|reset_fault`，`/rt/capabilities` 与按需自检未登记）；PP、升降、触边、保护停与
  模块/执行/安全摘要没有任何实现且硬件未定，与 `/rt/readiness`、`/rt/capabilities`、
  `/rt/sensors/state` 重叠；真空与电池按左右分路后由标准类型即可表达。名称表由用户 2026-11-04 给定。
- **提出人**：@kkozia188（rt_control）
- **影响域**：RT-Control（全部生产者）、Motion（cmd_vel、FJT、Rolling、真空阀、IMU、六维力、压力、
  传感器状态）、Autonomy（使能、泵、LED、电池、超声、红外、readiness）、Perception（头部、odom、
  TF）。不原子升级时：旧名的订阅方收不到任何数据、旧名的服务/Action 调用一直等不到服务端，
  两侧节点都正常启动且无报错；真空消费方若仍按 `VacuumState` 解析会完全收不到压力。必须同一
  SHA 发布，停机窗口内同时升级 RT-Control 与全部消费域；回滚为所有域同时回到 `c82f0e4`。

### 新增：在当前 main 上恢复 RT-Control 已固定的 Rolling 合同

- **接口**：M-09 `/rt/rolling_joint_control/update`，R-IN-06 `/rt/joint_control/set_mode`，
  R-IN-07 `/rt/rolling_joint_control/open`，R-IN-09 `/rt/rolling_joint_control/close`，
  R-OUT-07 `/rt/rolling_joint_control/state` 及其 Motion／RT 成员类型与命名 QoS。
- **原因**：`robot_driver main@2234eef` 固定的 `robot_interfaces@9aa2693` 已依赖完整 V3 Rolling
  类型，但 `robot_interfaces/main@e9dde70` 从共同祖先合入 N-17 后没有合入该 Rolling merge；
  直接从当前 main 发布 ELECTRI-152 新契约会使现有 driver 缺少生成头文件并停止编译。
- **提出人**：@kkozia（rt_control / motion）
- **影响域**：RT-Control 和 Motion。该段恢复 `9aa2693` 已使用的 wire schema，不重设计其协议；
  发布时仍须和本批其他破坏性 RT schema 使用同一 SHA，并由两域执行 FJT／Rolling 回归和回滚。

### 破坏性：RT-Control V3 泵阀、执行器与状态接口按职责重新划分

- **接口**：N-04 `/cmd_vel`；R-IN-04 `SetPumpEnabled`；R-IN-05 `/vacuum/valves/set`
  `SetVacuumValves`；新增 R-IN-12～17 的 RGBW、PP、升降、头部与保护复位接口；
  修改 R-OUT-03 `/joint_states`、R-OUT-05 `VacuumState`，新增 R-OUT-18～27 的
  真空事件、八路超声波、传感器状态、红外、IMU、左右六维力、模块／执行状态和保护状态；
  删除 `VacuumGrip` 及其旧成员类型。
- **原因**：ELECTRI-152 的 V3 拆垛接口评审确认 Autonomy 只管理共用泵，Motion 只管理左右
  独立阀并持续消费真实压力；旧 `VacuumGrip` 会隐式启停共用泵且无法表达左右独立压力、
  部分成功和未知输出。现有契约也没有 PP／升降／头部位置动作、传感器有效性、触边分阶段
  状态或模块能力表达，并仍登记已退役的 `/cmd_vel_safe` 和组件组间互斥假设。
- **提出人**：@kkozia（rt_control）
- **影响域**：RT-Control 是全部新增接口的生产者；Motion、Perception、Autonomy 及承载
  Navigation 职责的 Motion 域按注册表消费。该批次修改类型哈希、端点名称、生产／消费职责和
  终态语义，所有域必须锁定同一新 SHA 原子升级；新旧版本混跑时 ROS 2 节点可能正常启动，
  但同名 Topic／Service／Action 无法通信，旧真空客户端还可能与新阀 writer 竞争。
  升级时停止四域，先部署公共契约，再同步升级 RT 生产者和全部消费者并执行跨进程 smoke；
  回滚时四域共同恢复到本变更前 main SHA `e9dde707d477c6db86cfa7f1d2043365c7b2908c`，
  禁止只恢复旧 `/vacuum/grip`、`/cmd_vel_safe` 或单一消费域。

### 非破坏性：新增 RT-Control 设备自检与设备故障 DREE 错误码

- **接口**：`robot_system_interfaces/msg/ErrorCode` 新增常量 `RT_DEVICE_OFFLINE=1001`、`RT_DEVICE_IDENTITY_MISMATCH=1010`、`RT_DEVICE_FAULT=1028`、`RT_STO_ACTIVE=1070`、`RT_DEVICE_FAULT_RESETTABLE=1128`、`RT_DEVICE_FEEDBACK_STALE=1141`；`ErrorInfo` 字段不变
- **原因**：RT-Control 诊断重写需要按设备上报启动自检结果与驱动器故障。驱动器故障码（如零差 eRob 0x603F、Kinco 0x2601/0x2602）由厂家定义，不能按总线协议统一映射；按设计只把事件类放进 `ErrorInfo.code`，设备位置放 `source`、厂家原始码与原文放 `detail`，现有 RT 码没有设备离线、身份不符、设备故障（区分可复位与需人工排查）、STO 激活与反馈超时这些事件类
- **提出人**：@kkozia188（RT-Control）
- **影响域**：RT-Control 为生产者；注册表中携带 RT `ErrorInfo` 的消费方为 Autonomy（R-IN-05、R-OUT-09）与外部调用方（R-IN-03、R-IN-04），只会收到新的数值，`retryable` 仍由 R 位决定，无需改代码；各域随同一契约 SHA 升级

### 新增：N-17 为固定外参建图提供 Turn 边界切换协议

- **接口**：N-17 `/navigation/mapping/set_turn_state`，
  `robot_motion_interfaces/srv/SetMappingTurnState`；请求阶段为 `BEGIN_TURN` 或
  `TURN_COMPLETE`，以 `caller_id + turn_sequence` 关联一次 Turn，响应返回协议状态、
  活动/已应用序号、外参生效时间和公共 `ErrorInfo`。
- **原因**：固定外参建图原先只在启动时捕获一次 `base_footprint←LiDAR` TF；转台改变角度后，
  只能重启 mapping 才能重新捕获。上位机需要在 Turn 前可靠暂停 FAST-LIO 到底盘的融合输入，
  并在停稳且实时 TF 连续稳定后原子切换固定外参、丢弃旧里程计再恢复融合。
- **提出人**：@Carbine-P（motion / external）
- **影响域**：Motion/Navigation（生产者）与 Autonomy、external 上位机（消费者）必须使用同一
  `robot_interfaces` SHA。部署时先升级公共接口，再升级导航服务端和调用方，并执行
  BEGIN_TURN→实际 Turn→TURN_COMPLETE、重复请求、乱序拒绝及 TF 未稳定重试 smoke test；
  回滚时三方共同恢复到 N-17 引入前 SHA。

### 非破坏性：M-08 增加独立 Turn 与命名关节姿态任务

- **接口**：M-08 `/motion/execute_stage`
  `robot_motion_interfaces/action/ExecuteMotionStage` 新增独立阶段 `TURN`、
  `NAMED_JOINT_POSE`，Goal 新增 `turn_target_rad`、`named_joint_pose`；命名姿态固定为
  `REMOTE_CAMERA_VIEW` 与 `ARM_CONVERGED`。
- **原因**：Autonomy 需要在不建立抓取流程时，独立命令 Motion 旋转 Turn、到达远端拍照姿态
  或机械臂收敛姿态；旧 M-08 只表达 CAMERA_VIEW 和严格抓取阶段，无法区分这些可任意触发的
  单次动作与必须顺序执行的抓取流程。
- **提出人**：@231055558（motion）
- **影响域**：Motion（生产者）与 Autonomy（消费者）必须使用同一
  `robot_interfaces` SHA，并同步更新 Goal 构造、阶段校验和状态机。新旧 Action 类型哈希不同，
  不允许混跑；升级时停止 Autonomy 与 Motion，统一更新接口和两端实现后执行独立任务及完整
  PREGRASP→APPROACH→PLACE→HOME smoke test，回滚时两域共同恢复到本变更前 SHA。

### 破坏性：冻结跨域 `ErrorInfo` DREE 与 `DomainReadiness` 一致性语义

- **接口**：全部直接或间接携带 `robot_system_interfaces/msg/ErrorInfo` 的 Action、Service、
  `LocalizationStatus` 与四个 `DomainReadiness` Topic；`ErrorInfo.code` 从导航内部
  `string` 改为公共 `uint32 DREE`。`DomainReadiness` 字段集保持不变，冻结
  `ready/status/blockers/errors/map_version/producer_instance_id` 的一致性规则；契约版本
  0.6.1 → 0.7.0。
- **原因**：BQ-137 发现同一共享类型的 IDL 注释把 `code` 声明为导航内部字符串，而
  `ErrorCode.msg`、RT-Control 三个公共结果和其他域公共 Action/Service 又要求统一 DREE。
  注释还指向仓库中不存在的 `ErrorReport`，导致同一个 wire 字段没有唯一权威语义。
  接口所有者已裁决 `ErrorInfo` 是跨域公共错误载荷、`code` 权威采用数值 DREE；导航内部
  诊断标识留在 Motion/Navigation 域内类型，不进入公共 schema。同时确认当前
  `DomainReadiness` 是最终共享字段集，非地图能力必须令 `map_version=""`。
- **提出人**：@kkozia（共享契约 / rt_control）
- **影响域**：RT-Control、Motion/Navigation、Perception、Autonomy 及 external 调用方。
  所有生产者和消费者必须锁定同一 `robot_interfaces` SHA 原子升级；若混跑，ROS 2 类型
  哈希不同，节点可能正常启动但携带 `ErrorInfo` 的 Topic、Service 或 Action 无法通信。
  升级时先停止四域，统一更新契约及生产者/消费者后执行跨域 smoke；回滚时四域共同回到
  0.6.1 的 merge SHA `1a60d83d52aa97952c8dbb3baafb50b6a95b9e86`，禁止单域回滚。

### 非破坏性：`/joint_states` 频率按 RT-Control 实测修正为 125 Hz

- **接口**：R-OUT-03 `/joint_states`，`sensor_msgs/msg/JointState`；发布频率约束由
  100 Hz 修正为 125 Hz，最大年龄仍为 200 ms，wire schema、QoS 与消息内容不变。
- **原因**：ELECTRI-77 mock 契约套件在工控机 Domain 142 实测为 125 Hz；RT-Control 的
  `controller_manager` 以 250 Hz 更新，配置的 100 Hz 不是其因数，运行时会向上量化到
  125 Hz。契约频率必须描述消费方实际接收的数据率，而不是未生效的配置字面值；
  `robot_driver` BQ-135 已冻结该实测结论，并要求控制器配置保持不变。
- **提出人**：@kkozia（rt_control / 契约）
- **影响域**：Motion、Perception、Autonomy。频率只升不降，按 100 Hz 预算的消费代码
  不会因本修正失效；各域应以 125 Hz 估算负载，并继续按最大年龄 200 ms 判断新鲜度。

### 破坏性：P-01/P-02 在公共 wire 上显式绑定任务、场景、执行臂和吸取方式

- **接口**：P-01 `/perception/build_wall_task_plan`
  `robot_perception_interfaces/action/BuildWallTaskPlan` Goal 新增 `task_id`、
  `scene_profile_id`，`WallTaskPlan` 新增 `scene_id`；P-02
  `/perception/refine_sequence_poses` Goal 新增 `expected_scene_id`、`arms`、
  `suction_modes`；`BoxPose` 新增 `arm`、`suction_mode` 及对应常量。
- **原因**：旧 wire 只能靠 Perception 进程内账本把 P-02 的数字箱号还原为 P-01
  场景、左右臂和吸取表面，Autonomy 无法独立核对请求是否属于当前任务，进程重启或
  错序请求也缺少可审计的 wire 证据。显式字段使 P-02 能按同任务、同场景、同序、
  同箱、同臂、同吸取方式失败关闭。
- **提出人**：@Edols22（perception）
- **影响域**：perception（生产者）与 autonomy（P-01/P-02 消费者）必须在同一部署窗口
  使用同一 `robot_interfaces` SHA，并同步更新 Goal/Result 构造和校验。
  **不原子升级的后果**：Action 类型哈希不同，两侧节点即使正常启动也无法发现或交换
  Goal/Result。迁移时先停止 Autonomy 与 Perception，升级公共接口，再升级 Perception、
  Autonomy 并执行 P-01→P-02 smoke test；回滚时两域统一回到本变更前 SHA。

### 非破坏性：补齐 Perception 生产者已经使用的集中 DREE 错误码

- **接口**：`robot_system_interfaces/msg/ErrorCode` 新增
  `PERC_STANDOFF_TABLE_MISMATCH=2010`、`PERC_CAMERA_FAULT=2020`、
  `PERC_INCOMPLETE_WALL=2040`、`PERC_INTERNAL_ERROR=2090`、
  `PERC_CAPTURE_FAILED=2140`、`PERC_BOX_NOT_FOUND=2141`、
  `PERC_POSE_UNRELIABLE=2142`。
- **原因**：Perception 的 P-01/P-02 adapter 已按这些数值返回确定错误，但 e826 权威
  `ErrorCode.msg` 没有对应常量，消费方只能收到无法从公共事实源解释的裸数值。
- **提出人**：@Edols22（perception）
- **影响域**：perception 生产者和所有读取公共 `ErrorInfo` 的 autonomy、motion、
  rt_control 消费方需统一升级仓库 SHA；新增常量不改变 `ErrorInfo` 载荷字段，但禁止
  长期混用不同契约 SHA。
### 破坏性：导航公共接口迁入 Motion 并采用语义地标导航 schema

- **接口**：N-01 `/navigation/navigate_to_pose`
  `robot_motion_interfaces/action/NavigateToPoseTask` 改为 `target_name + map_version`
  导航请求；新增 N-10～N-16 语义地图 endpoint 及 `Landmark`、`LandmarkArray`、
  `AddLandmark`、`AddCurrentLandmark`、`UpdateLandmark`、`RemoveLandmark`、
  `GetLandmark`、`GetSemanticMap`；N-05 `LocalizationStatus` 迁入
  `robot_motion_interfaces`。P-NAV-01 `/odom` 与 P-NAV-02 `/tf` 的定位边改由
  Navigation/Motion 生产并供 Perception 查询；`/navigation/semanticmap/*` 明确供
  Perception 管理 landmark；删除跨域 N-09 `/navigation/scan`，Nav2 内部扫描使用
  `/nav/scan`；删除跨域 N-07 `/map`，Motion/Navigation 内部地图使用 `/nav/map`。
  共享 `ErrorInfo`、`ErrorCode`、`DomainReadiness` 与导航当前错误/readiness schema 对齐。
- **原因**：导航实现已经以 `robot_navigation_interface` 中的 `target_name + map_version`
  语义地标接口作为新接口来源，但中央契约仍登记为 `station_nav_pose` 直传接口，并把
  定位状态与地图归到 Perception。两套 schema 会导致仿真导航和整机集成使用不同
  Action/Service 类型，联调时 `/navigation/navigate_to_pose` 无法匹配或语义相反。
- **提出人**：@kkozia（motion / navigation）
- **影响域**：motion/navigation（生产者）、autonomy 与 external 调用方（消费者）。
  **不原子升级的后果**：ROS 2 Action/Service 类型全名或字段不同，节点可启动但 goal/service
  调用无法匹配；即使名称相同，旧消费方发送 `station_nav_pose` 与新服务端期待
  `target_name + map_version` 也会失败。相关域必须使用同一 `robot_interfaces` SHA。
### 破坏性：Motion 收口为单一五阶段动作并移交真空编排职责

- **接口**：新增 M-08 `/motion/execute_stage`
  `robot_motion_interfaces/action/ExecuteMotionStage` 及成员类型
  `DualArmPoseTargets`；删除 M-01 `/motion/move_to_camera_view_pose`、M-02
  `/motion/plan_and_execute_pick`、M-03 `/motion/plan_and_execute_place`；R-IN-05
  `/vacuum/grip` 的消费方由 Motion 改为 Autonomy；补充 Motion 阶段、状态、IK、轨迹和
  跟踪错误码。
- **原因**：运控实现已经按可选 CAMERA_VIEW 及 PREGRASP、APPROACH、PLACE、HOME 五个可独立
  确认的机械阶段运行，旧接口却把接近、吸附、抽离、放置和释放封装进三个粗粒度 Action，
  导致 Autonomy 无法在机械阶段之间编排真空，也迫使 Motion 接收箱号和感知内部载荷。
- **提出人**：@kkozia（motion / 契约）
- **影响域**：motion 迁移到 M-08 并停止调用真空接口；autonomy 改为顺序调用 M-08，且在
  APPROACH/PLACE 边界调用 R-IN-05；rt_control 保持 R-IN-05 服务端但更新授权消费者。
  **不原子升级的后果**：旧 Autonomy 仍查找已删除的三个 Action，新 Motion 只提供 M-08，
  ROS 2 节点虽可启动但动作端点无法发现；真空职责只升级一端还会造成无人发送吸放命令或
  Motion 与 Autonomy 重复发送物理命令。
- **迁移与回滚**：在同一部署窗口先停止 Autonomy 与 Motion，再升级公共接口、Motion、
  Autonomy，最后核对 RT-Control 授权边界并执行五阶段 smoke test；回滚时三域统一回到本
  变更前的同一仓库 SHA，禁止只恢复旧 Action 客户端或服务端。

### 破坏性：统一 P-01 退避距离并明确 P-01/P-02 位姿语义

- **接口**：P-01 `robot_perception_interfaces/action/BuildWallTaskPlan`、P-02
  `robot_perception_interfaces/action/RefineSequencePoses`，以及成员类型 `BoxPose`、
  `PickSequence`、`WallTaskPlan`。P-01 固定为 25 箱、15 序列；所有箱墙排统一使用
  `station_standoff_m=0.74 m`；P-01/P-02 的 `BoxPose.pose` 明确为吸取表面接触位姿。
- **原因**：旧契约同时出现“13～15 序列”和“固定 15 序列”，历史退避表使用
  0.70/0.90 m，而已验收的感知策略统一使用 0.74 m；`BoxPose.pose` 也未明确区分箱体
  几何中心与吸取接触点。这些差异会导致 Autonomy/Motion 对同一合法消息产生不同解释。
- **提出人**：@Edols22（perception / 契约）
- **影响域**：perception（按 0.74 m 生成计划和接触位姿）、autonomy（固定消费 15 序列并
  原样转发位姿）、motion（不得重算退避或把接触位姿解释为箱体中心）。三域必须升级到
  同一 `robot_interfaces` SHA。**不原子升级的后果**：wire schema 虽可反序列化，但旧
  消费方会按 0.70/0.90 m 或箱体中心解释新计划，产生错误导航位置或抓取目标。
- **迁移与回滚**：合并后先更新 Perception 生产者，再在同一部署窗口更新 Autonomy 和
  Motion 消费者；跨域 smoke test 必须核对 15 序列、0.74 m 和接触位姿。回滚时三域统一
  回到本变更前的同一仓库 SHA，禁止只回滚单域。

### 破坏性：公共 IDL 改为按 endpoint 提供方所属域归档

- **接口**：G-01 迁入 `robot_autonomy_interfaces`；P-01、P-02、P-03、N-05
  及感知载荷迁入 `robot_perception_interfaces`；N-01、M-01～M-03 迁入
  `robot_motion_interfaces`；R-IN-03～05、R-OUT-05、R-OUT-06 及真空成员类型
  由 `robot_control_interfaces` 改名为 `robot_rt_control_interfaces`；删除
  `robot_task_interfaces` 与 `robot_navigation_interfaces`。`robot_system_interfaces`
  继续作为四域共享基础类型包。
- **原因**：原 `robot_task_interfaces` 同时容纳 Autonomy、Perception 和 Motion
  的 Action，`robot_navigation_interfaces` 又同时容纳 Motion 提供的导航 Action
  与 Perception 提供的定位状态。包名无法回答“谁对 schema 负责”，
  还会诱导消费域复制同一 IDL。改为提供方唯一归档后，包目录表达
  schema 所有权，`endpoints.yaml` 和生成的分域视图表达完整生产/消费关系。
- **提出人**：@kkozia（rt_control / 契约）
- **影响域**：rt_control、perception、motion、autonomy 及所有外部调用方。
  **不原子升级的后果**：ROS 2 类型全名包含 package，只更新一端时，节点仍能正常
  启动但 Topic、Service 和 Action 无法匹配。四域必须在同一发布窗口更新
  import/include、`package.xml` 与 `source-lock.yaml` 的契约 SHA。

### 破坏性：RT-Control 公共 IDL 收敛真实 IO 并统一 `ErrorInfo` 错误载荷

- **接口**：R-IN-03 `SetControlEnabled`、R-IN-04 `SetPumpEnabled`、R-IN-05
  `VacuumGrip`、R-OUT-05 `VacuumState`、R-OUT-06 `SafetyState`、R-OUT-09
  `DomainReadiness` 及三个真空成员类型；新增 `VacuumChannelFeedback`。
  `SetControlEnabled.Response`、`SetPumpEnabled.Response` 和 `VacuumGrip.Result`
  的顶层失败载荷统一为 `robot_system_interfaces/ErrorInfo`。
- **原因**：真空与状态字段继续以 `robot_driver main` 能够填写的 PLC 离散量
  `left/right attached`、字符串通道和已实现安全摘要为准，不引入压力值、
  UUID、schema hash 或硬安全链推测。但把同一 RT-Control 失败分别表达成
  service 内嵌枚举、`uint16 error_code + string message` 和 Action 的纯字符串
  `error`，会迫使 Motion/运维对每个 endpoint 编写不同转换，也无法统一表达
  `retryable`。最终裁决是公共边界统一 `ErrorInfo`，RT-Control 在非实时
  `control_api_adapter` 中将现有域内结果映射为 DREE 错误码；不修改 enable manager、
  PLC 或 250 Hz 控制环的内部语义。
- **提出人**：@kkozia（rt_control / 契约）
- **影响域**：rt_control（全部生产者）、motion（VacuumGrip 客户端）、perception、motion、
  autonomy（SafetyState 消费者）及 autonomy（VacuumState、DomainReadiness 消费者）。
  **不原子升级的后果**：同名 endpoint 的类型字段和常量值不同，ROS 2 两侧节点仍可启动，
  但服务、Action 或 Topic 无法匹配/反序列化；四域必须使用同一个接口仓库 SHA 原子升级。

### 新增：分别登记 R-OUT-01 `/tf` 与 R-OUT-01S `/tf_static`

- **接口**：`endpoints.yaml` 新增 R-OUT-01 `/tf` 与 R-OUT-01S `/tf_static`；
  R-OUT-01 与 P-NAV-02 标记 `multi_producer: true`，`/tf_static` 使用 `Q_LATCHED`
- **原因**：R-OUT-01 在契约总表里一直存在，但注册表漏登记 —— 把总表改为从
  `endpoints.yaml` 生成时才暴露：若不补，生成会**静默丢掉一个 endpoint**。
  补入后 `contract_gate.py` 报出 `/tf` 有两个生产者。这不是错误：`/tf` 天生是多
  发布者 topic，Perception 发 `map → odom`，RT-Control 发本体边，契约 6.11 的措辞
  是"每一条**坐标关系**只允许一个权威发布者"—— 唯一性按边判定而非按 topic 判定。
  是门禁规则写窄了，故加 `multi_producer` 标记而非放宽契约。`/tf_static` 是独立 ROS
  Topic 和独立 QoS，埋在 `/tf` 的备注中无法被机器门禁识别，因此单独登记。
- **提出人**：@kkozia（任务规划 / 契约）
- **影响域**：无（补登记既有 endpoint，实现未变）。

### 新增：接口总表改为从 endpoints.yaml 生成

- **接口**：`endpoints.yaml` 每个 endpoint 新增 `constraint` 字段（29 条）；
  新增生成产物 `contract/interface-table.md`；`gen_domain_views.py` 增
  `--master-table` 参数并纳入 CI 校验
- **原因**：`cross-domain-interfaces.md` 第 5 节的 59 行表格与 `endpoints.yaml`
  是同一份事实的两处副本，必须人工保持同步而没有强制机制 —— 正是"单一事实源"
  原则要消除的形态。改为生成后契约文档只保留不可机器化的部分（调用方向、
  QoS 定义、运行规则、错误码规则、TaskPhase 常量、验收清单），第 5 节从 59 行
  缩为 17 行指针。表格里的"关键约束"列此前只存在于 Markdown，已搬进
  `constraint` 字段，否则生成会丢语义。
- **提出人**：@kkozia（任务规划 / 契约）
- **影响域**：无（文档生成方式变更，wire 格式与字段不变）。
  各域改看 `contract/interface-table.md` 或自己域的 `contract/views/<域>.md`。

### 非破坏性：`/joint_states` 与 `/battery_state` 频率按实机对齐

- **接口**：R-OUT-03 `/joint_states` 草案 50 Hz → **100 Hz**（并注明只含 14 个 EtherCAT
  机械轴，不含履带关节）；R-OUT-04 `/battery_state` 1 Hz → **0.2 Hz**（BMS 周期 5 s）；
  R-OUT-02 `/wheel/odom` 补注 `frame_id=odom`、`child_frame_id=base_footprint`
- **原因**：契约这三处的数值必须以当前 `robot_driver main` 的可执行配置为准 ——
  `joint_state_broadcaster.update_rate` 固定为 100，BMS 上报周期实为 5 s。
  契约里的频率是各域做时序预算和新鲜度判断的依据，写错会导致消费方按不存在的
  频率设置超时。同时 rt-control 明确 `enable_odom_tf=false`，只发 `/wheel/odom`
  消息而不发 `odom → base_footprint` TF，该 TF 归属此前是契约空洞，一并补进 6.11。
- **提出人**：@kkozia（任务规划 / 契约）；实测值由 rt-control 提供
- **影响域**：无（仅频率与说明修正，字段与 wire 格式不变）。
  Motion、Perception、Autonomy 应按 100 Hz 数据源和最大年龄 200 ms 设置新鲜度检查。

### 破坏性：删除 R-OUT-07 / R-OUT-08，模型版本一致性改为靠仓库引用

- **接口**：删除 endpoint R-OUT-07 `/robot_model/info`、R-OUT-08 `/calibration/info`
  及类型 `robot_system_interfaces/msg/RobotModelInfo`、`CalibrationInfo`；
  `WallTaskPlan` 删除 `model_hash`、`calibration_hash` 两个字段
- **原因**：rt-control 实机从未实现这两个 topic。改为四域通过
  `release/source-lock.yaml` 引用**同一个 `robot_description` commit** 保证一致性 ——
  URDF、标定数据和退避表都在该仓库内，构建期即可验证，比运行期 hash 对账更强。
  特殊情况需要其他版本模型时在该仓库另开分支单独引用。同一事实若有仓库 SHA 与运行期
  hash 两个来源，两者必须保持同步而这个同步没有强制机制；删掉运行期那份消除了矛盾面。
  `WallTaskPlan` 的两个 hash 字段随之失去对账目标，按"说不出哪个消费者读它就不加"删除。
- **提出人**：@kkozia（任务规划 / 契约）
- **影响域**：perception（不再填写两个 hash 字段）、
  motion 与 autonomy（原本也未订阅这两个 topic）。
  **不原子升级的后果**：`WallTaskPlan` 是 P-01 Result 的载荷，删字段改变 wire 格式，
  Perception 与 Autonomy 版本不一致时 P-01 Result 无法反序列化，计划阶段即失败。
  **已登记风险**：删除运行期校验后，若某域部署了与 source-lock 不一致的镜像，
  运行期无法发现，发布纪律成为唯一防线。当前 `DomainReadiness` 不承载契约、模型或标定
  版本；`map_version` 只在准入依赖语义地图时填写，不能用于替代 source-lock。

### 非破坏性：修正 RT-Control 的消费关系与真空状态订阅方

- **接口**：P-NAV-02 `/tf` 的消费者删除 rt_control；R-OUT-05 `/vacuum/state` 的消费者
  删除 motion，仅保留 autonomy；R-OUT-01S `/tf_static` 由 RT-Control 发布给三域
- **原因**：`robot_driver main` 没有 TF subscription 或 `TransformListener`，RT-Control 不消费
  Perception 的 `map → odom`；Motion 通过 VacuumGrip Result 获取抓取终态，不订阅真空状态，
  `/vacuum/state` 按既有裁决只交给 Autonomy。错误登记会制造不存在的运行依赖。
- **提出人**：@kkozia（rt_control / 契约）
- **影响域**：rt_control、motion、autonomy；wire 格式不变，只删除错误依赖边。

### 新增：错误码落地为集中常量 `ErrorCode.msg`，采用 DREE 四位编码

- **接口**：新增 `robot_system_interfaces/msg/ErrorCode`，55 个常量。
  四位编码 **D R E E**：D=域归属（0 通用 / 1 RT-Control / 2 Perception / 3 Motion /
  4 Autonomy），R=是否可机器自主恢复（0/1），EE=事件分类（00 通信 / 10 配置 /
  20 硬件 / 30 环境 / 40 数据 / 50 求解 / 60 执行 / 70 安全 / 80 任务 / 90 内部）。
  其中 9 个 RT-Control 增量码覆盖 reset/disable/restart、泵命令拒绝、可能持箱、
  内部服务暂不可用、enable manager 未就绪、操作进行中与 PLC 暂不可用。
  配套 `tools/error_code_gate.py` 在 CI 校验编码规则。
- **原因**：契约此前只写"错误码按域分段，具体分段表随统一 interfaces package 落地"，
  但分段表从未落地 —— `ErrorInfo.code` 是个无取值来源的 `uint32`，各域只能各自编号，
  必然冲突。更关键的是**只有分段规则、没有段内分类规则**，加码时无依据可循。
  确定受众是 Autonomy 域与现场运维后，分类维度按其实际问题设计：第 1 位答"该找谁"、
  第 2 位答"要不要等机器自愈"、后两位答"往哪查"。恢复性入编码是有意的冗余 ——
  同一事件按可恢复性分成两个码（如 `RT_DRIVE_FAULT=1020` 需人工复位
  vs `RT_FIELDBUS_OFFLINE=1120` 等重连），让人看码即知处置方式。
- **提出人**：@kkozia（任务规划 / 契约）；分类维度由用户指定
- **影响域**：无（新增类型，现有字段与 wire 格式不变）。各域在自己 D 段内扩充是
  非破坏性变更；D=0 通用段扩充需契约评审。
  **注意**：改变某个码的第 2 位即改变其数值，属破坏性变更 —— 可恢复性判断应在
  引入该码时做扎实。第 2 位必须与 `ErrorInfo.retryable` 一致，由 CI 校验；
  Autonomy 的重试判定只读 `retryable`，不解析 `code`。

### 破坏性：M-01 改为转发 P-01 的重拍位，`PickSequence` 补齐工位与重拍位

- **接口**：`PickSequence` 新增 `string station_id` 与 `CameraViewPose[] camera_view_poses`；
  新增类型 `robot_task_interfaces/msg/CameraViewPose`（`arm` / `box_id` / `pose`，
  `ARM_LEFT=0`、`ARM_RIGHT=1`）；`MoveToCameraViewPose.Goal` 的 `string[] box_ids`
  改为 `CameraViewPose[] camera_view_poses`
- **原因**：抓取计划确定由 Perception 产出（含序列、工位、到站位姿、近距离重拍位），
  但原 IDL 只表达了序列与到站位姿，重拍位和工位在契约里没有落点 —— M-01 只收到
  `box_ids`，等于要求 Motion 自行解算观测位姿，与"计划由 Perception 产出、
  下游不重算"矛盾。重拍位必须绑定到具体臂（左/右），否则双箱序列无法表达哪条臂
  拍哪个箱。补齐后 M-01 退化为纯执行，消除了同一位姿两处解算的风险。
- **提出人**：@kkozia（任务规划 / 契约）
- **影响域**：perception（产出新增字段）、motion（M-01 改为执行给定位姿，
  删除自行解算逻辑）、autonomy（原样转发计划中的重拍位）。
  **不原子升级的后果**：`MoveToCameraViewPose.Goal` 字段类型改变，Autonomy 与 Motion
  版本不一致时 Action 类型不匹配、Goal 无法送达，取箱前卡住。必须同批发布。

### 破坏性：`PickSequence` 新增 `wall_row` 与 `station_standoff_m`，固化退避表

- **接口**：`PickSequence` 新增 `uint8 wall_row`（**0 = 最下排，向上递增**）与
  `float32 station_standoff_m`（实际使用的退避距离，单位 m）；契约 2.1 新增退避表与
  "序列不得跨退避组"约束
- **原因**：`station_nav_pose` 由"箱墙列面心 → 法向量与 XY 方向平均值 → X 方向回退
  退避距离"导出，退避距离**按箱墙排取值不同**：下两排 0.70 m，上三排 0.90 m
  （上排取箱手臂俯仰行程更大，底盘必须停得更远）。既然是按排查表而非全局常量，
  按"单一事实源"原则它就应当作为计划数据显式出现，而不是散在感知实现里的隐式配置。
  该表由运控拥有、Perception 消费，是跨部门配置依赖：夹具或臂长变化时若不同步更新，
  几何计算仍成功、位姿仍是合法 PoseStamped、底盘仍会开过去，但手臂够不着，
  且任何一层都不报错 —— 属于**静默错误**。让感知回报实际使用值，可把配置漂移从
  "现场才暴露"提前到"运行期可核对"。
- **提出人**：@kkozia（任务规划 / 契约）；退避表数值由机械臂运控部提供
- **影响域**：perception（产出两个新字段，按 `wall_row` 查表）、
  autonomy（原样转发）、motion 与观测工具（可选核对配置一致性）。
  **不原子升级的后果**：`PickSequence` 是 `WallTaskPlan` 的成员，字段增加改变 wire 格式，
  Perception 与 Autonomy 版本不一致时 P-01 的 Result 无法反序列化，计划阶段即失败。
  配套动作：退避表纳入机器人模型版本校验范围。
  另：序列的箱不得跨退避组（`wall_row` 1|2 边界），否则单个 `station_standoff_m`
  无法表达本序列退避距离；同组内是否跨排为待定项。编号方向反了会让下排用 0.90 m、
  上排用 0.70 m，几何计算仍成功、位姿仍合法，只在现场暴露 —— 已列入边界验收清单。

### 破坏性：删除底盘软件门 N-02 / N-03 / M-07 及其对账协议

- **接口**：删除 `robot_navigation_interfaces/srv/SetBaseMotionInhibit`（N-02）、
  `robot_navigation_interfaces/msg/BaseMotionGateState`（N-03）、
  `robot_navigation_interfaces/msg/BaseMotionGateToken`、
  `robot_motion_interfaces/msg/BaseTravelReadiness`（M-07）；
  `robot_motion_interfaces` 包整体取消（M-07 是其唯一类型），公共包 6 个减为 5 个；
  `PlanAndExecutePick.Goal` 与 `PlanAndExecutePlace.Goal` 删除 `gate_owner`、`gate_token`
- **原因**：这套协议守护的全部事实都在 Motion 域内 —— `/cmd_vel_safe` 的唯一生产者是
  Motion，M-01/M-02/M-03 的服务端也是 Motion，手臂构型与活动 goal 是其自有状态；
  M-07 四项公式的数据来源逐项检查后同样全在 Motion 手里。把域内不变量做成跨域协议，
  迫使 Autonomy 为跨域通信的不可靠性自建 generation/epoch 版本对账、五条件采纳判定和
  CAS 线性化点重读，占契约正文约四分之一，且违反"判定权归产生事实的一方、
  调用方不重算服务端判定"。互斥改由 Motion 在 Action Goal 拒绝阶段自行判定，
  用 ROS 2 原生机制替代自建对账，安全性更强 —— Motion 拿自己的实时状态直接判，
  没有跨网络的信息损失，也不存在 Autonomy 对账失败导致的误判。
- **提出人**：@kkozia（任务规划 / 契约）
- **影响域**：motion（删除三个服务端与发布者，改为 Goal 拒绝）、
  autonomy（删除全部 acquire/release 与对账逻辑，不再持有互斥状态）。
  **不原子升级的后果**：Autonomy 若仍调用已删除的 N-02，Service 不存在会导致调用超时，
  按现有 fail-closed 逻辑会卡在取箱前不再推进；Motion 若未实现 Goal 拒绝，
  则互斥不变量在两侧都无人保证 —— 手臂可能在底盘可动时伸出。必须同批发布。
  另：`ExecuteDemoTask.Feedback` 的 TaskPhase 2、4、6、12 失去对应行为，编号保留不动
  （重编号会改变既有常量语义，收益仅为去掉四个未用值），Autonomy 不再上报这四个值。

## [0.2.0] - 2026-08-02

### 破坏性：公共接口包前缀 `alfa_*` 统一改为 `robot_*`

- **接口**：全部 6 个公共包 —— `robot_task_interfaces`、`robot_system_interfaces`、
  `robot_navigation_interfaces`、`robot_motion_interfaces`、
  `robot_control_interfaces`、`robot_perception_interfaces`
- **原因**：组织下 7 个仓库全部使用 `robot_` 前缀，但接口总表沿用历史 `alfa_` 前缀，
  且这批包此前从未落地为真实 IDL。落地时若保留 `alfa_`，会长期存在
  "仓库叫 robot_、类型叫 alfa_、导航里还有 alfa_nav_interfaces" 的三重命名混乱。
- **提出人**：@kkozia（system）
- **影响域**：rt_control、perception、motion、autonomy。纯改包名，字段不变，
  但 wire 上类型全名改变，四域必须同批切换。

### 破坏性：`/cmd_vel_safe` 由 `TwistStamped` 改为 `Twist`，看门狗改为 500 ms

- **接口**：N-04、R-IN-01 `/cmd_vel_safe` —— `geometry_msgs/msg/TwistStamped`
  → `geometry_msgs/msg/Twist`
- **原因**：底盘速度指令不需要按消息 stamp 做时序对齐，`TwistStamped` 的 header
  在本链路无消费者。改用 `Twist` 后消息无时间戳，看门狗判据必须同步从
  "200 ms 消息年龄" 改为 "500 ms 本地接收间隔"，`Q_CONTROL` 的 lifespan 也必须
  从 200 ms 放宽到 500 ms —— 否则消息会在看门狗到期前先被 DDS 丢弃，两个数字互相打架。
- **提出人**：@kkozia（system）
- **影响域**：motion（唯一生产者）、rt_control（唯一消费者）。
  **不原子升级的后果**：topic 类型不匹配，两侧节点都正常启动、日志无任何报错，
  但底盘完全收不到速度指令。必须同批发布。

### 破坏性：移除 `PlcIoState` 与 `RtEnable`

- **接口**：删除 `robot_interfaces/msg/PlcIoState`（`/plc/io_state`）与
  `robot_interfaces/srv/RtEnable`（`/rt/enable`、`/rt/disable`、`/rt/reset_fault`）
- **原因**：这两个类型是 RT-Control 域内接口 —— 三个 topic/service 名在跨域接口总表中
  均无对应 ID。公共契约仓库只收录域间接口，域内接口由各域自持。它们已迁至
  `robot_driver` 的 `rt_control_interfaces`，同时消除了此前公共仓库与
  `robot_driver/src/interfaces/robot_interfaces/` 两份同名副本的双事实源问题。
- **提出人**：@kkozia（rt_control）
- **影响域**：rt_control。`enable_manager` 与 `plc_node` 改依赖
  `rt_control_interfaces`。其他三域从未依赖这两个类型。

### 新增：落地接口总表点名的全部域间类型

- **接口**：G-01、P-01～P-04、N-01～N-03、N-05、M-01～M-03、M-06、M-07、
  R-IN-03～R-IN-05、R-OUT-05～R-OUT-09
- **原因**：`cross-domain-interfaces.md` 自称"接口冻结基线"，但其点名的 6 个接口包
  在全组织零命中 —— 冻结条目此前只有文字、没有可编译 IDL，各域只能自建接口包或
  互相猜字段。本次将总表条目逐条落为 IDL，并加 CI 双向闭合校验防止再次漂移。
- **提出人**：@kkozia（system）
- **影响域**：四域全部。首次落地，无存量消费者需要迁移。
