# 舵轮共同相位轨迹：导航与实机集成候选契约

## 范围与隔离

本文件配套 `contract/endpoints.yaml` 与新 IDL；只描述本地离线实现，**未发布、未部署、未经硬件验证**。

2026-12-08 集成分支 `feature/swerve-trajectory-integration` 从 main
`df6f51071392aea393c5dc4f4e57da4986218b82` 建立，只集成舵轮轨迹接口，不撤销主线已有接口。
四份轨迹消息的字段类型、顺序、常量保持旧轨迹候选
`d9bdf9de22de281fc44f5a324e94095500d56f61`；本轮仅澄清注释中的 TRACK/STOP 口径。
驱动行为基线是 `robot_driver` 的 `21805c76a37bdf206f06d82ffb346939841fd9b1`。
源码副本目录名、字段名集合或“仿真能运行”都不能替代完整提交与生成 typesupport 的一致性证据。

`SwerveTrajectoryConfiguration` 的五项能力字段**均已存在**，不再新增或重排：

```text
max_equivalent_jerk
max_linear_deceleration
max_braking_jerk
max_centripetal_acceleration
max_steering_braking_acceleration
max_steering_braking_jerk
minimum_lead_s
```

尤其不能把两个转向制动字段移到 `max_steering_jerk` 后面。Navigation、RT-Control 和
Gazebo 在选定最终集成提交后统一构建消息及其消费者，不混用旧安装目录生成的消息库。


| Endpoint | 类型 | 方向 | QoS |
| --- | --- | --- | --- |
| N-08 `/rt/base/trajectory/command` | `robot_navigation_interfaces/msg/SwerveTrajectoryCommand` | Navigation → RT-Control | Q_CONTROL |
| R-OUT-33 `/rt/base/trajectory/state` | `robot_rt_control_interfaces/msg/SwerveTrajectoryStateV2` | RT-Control → Navigation | Q_ROLLING_STATE |
| R-OUT-33C `/rt/base/trajectory/configuration` | `robot_rt_control_interfaces/msg/SwerveTrajectoryConfigurationSnapshot` | RT-Control → Navigation | Q_LATCHED |

命令和状态各只有一个授权生产者。`SwerveTrajectorySegment` 作为共享数值成员归 system；
`SwerveTrajectoryConfiguration` 是 RT 提供的状态成员；没有 RT → navigation schema 依赖。
所有数组固定长度或显式上限，无字符串、无无界序列。容量 16 是协议容量，不是硬件能力推断。

- `SwerveController` 仅在 configure-time 显式选择 `command_mode=trajectory` 后创建此输入；
  默认 `velocity` 保持现网 N-04。两种订阅不能同时控制；配置改变必须停用、重新配置、重新激活。
- 仍受已有 enable、lifecycle、故障与 `VELOCITY_READY` 准入约束。R-IN-23 枚举不增加新值，
  不复用底盘 FJT 的位置模式；转向原 CSP、行走原 CSV 不变。
- TRACK 使用普通运动限值，STOP 使用独立制动限值。允许原地旋转，但 N-07 Bool 不为本模式授予增强旋转限值。
- R-OUT-31/31C 原 27+4×16=91 个 v1 字段及所有既有索引保持不变。
  不发布被撤回的 31+4×15 布局；新 typed 状态不是旧数组别名，旧客户端不会自动接入。
  旧速度接口 ready 关闭不影响 R-OUT-32 实测关节反馈：健康轨迹模式仍发布实测关节；
  首帧或断流恢复初期没有可信舵速时保持 NaN，不能用参考速度或零值伪造实际停稳。

## 完整几何与同一采样语义

`segments` 长度 1..16；各 `duration_s` 有限且 >0。段起点是此前段长之和，
段内 `u=(s-segment_start)/duration_s`。`vx/vy/omega[0..5]` 为升幂五阶系数，
不是采样点、Bernstein 系数或实际时间的未归一化系数。`s` 单位秒。
车体坐标为 `base_footprint`：x 向前、y 向左、z 向上，yaw 逆时针为正；
`vx/vy` 系数为 m/s，`omega` 系数为 rad/s。
对 s 求一、二阶导数时分别包含 `1/duration_s`、`1/duration_s²`。

所有逐轮数组按**物理 module1、2、3、4** 固定顺序，不允许重排、不以 FL/FR/RL/RR 替代身份。
初始转向角使用现有外编码器映射、校准后的连续车体 theta 坐标，不直接使用 URDF 关节方向值。
各段的 `steering_angle/rate/acceleration[4]` 是段首连续分支及对 s 的导数
（rad、rad/s、rad/s²），不是四条可任意指定的独立舵角轨迹。

`kind=STEER` 段是原地同步转舵：`vx/vy/omega` 系数必须全为零（任何轮都不滚动），
模块 i 的舵角为 `theta_i(u)=Σ steering_coefficients[6i+k]·u^k`，与段首分支/导数一致，
舵速、舵加速度、舵 jerk 同样按 `1/duration_s` 的幂换算并受普通转向限值约束。
`kind=MOTION` 段的 `steering_coefficients` 必须全为零。STEER 段由导航侧共同规划器生成
（四轮按同一 S 曲线、按各自转角比例同步），RT 只准入和执行，不补段、不重定时。

中心轮模型：模块位置 `(x_i,y_i)` 处向量为 `(vx-omega*y_i, vy+omega*x_i)`。
舵角和带符号轮面速度必须共同重构该向量。零速不伪造 epsilon，
零速点用能证明连续的分支/导数处理；无法证明则整条拒绝。
不得逐轮选择“最近角”、临时翻转 pi 或重选符号。导航与 RT 使用同一模型、采样和分支语义。

段间要求 body velocity/acceleration 与 steering angle/rate/acceleration 连续；body jerk
允许在段间跳变（jerk 受限的 S 曲线本身就是分段恒 jerk），转向电机所需的舵加速度连续性
仍单独校验；
新路径首点还须与旧路径在 `replace_from` 的参考及同一分支连续。
HOLDING 起步须与可信实测初始角和静止参考一致。数值比较仅容纳共同数学实现的舍入误差，
不能借容差隐藏运动跳变或自行推测物理误差；无法证明连续即拒绝。

命令传输**完整不可变几何，包括停车储备**。必须满足
`0 < track_end_s < sum(duration_s)`，`track_end_s` 是正常执行截止，而不是最后一段末尾。
配置公开 `max_update_period_s`（有限正数，控制器允许的最大实际更新周期）。正常执行最迟在
`s >= track_end_s - max_update_period_s` 所在周期启动停车，授权截止同样提前至少一个该周期；
导航必须保留这一个周期的启动余量，不能把 track_end_s 或授权端点作为还能执行的采样点。
若实时更新超过该配置上界，按执行故障处理，不能通过越过已证明可停域继续 TRACK。
接收方不得补段、裁剪、重定时、平移时间轴或重新优化正常轨迹。
非 RT worker 只能验证准入、构造分支图/跨段保守界/固定容量缓存；不能改变输入几何。
有限个采样点不构成全域限值或可停性证明；任一段超限、连续性或界无法证明即整条拒绝。

TRACK 下共同相位 `ds/dt=1, d²s/dt²=d³s/dt³=0`。
STOPPING 只修改**一个所有轮共享的相位**，不对四轮独立刹车或重新优化车体路径。
令车体路径 twist 为 U(s)，则实际 twist 为 `U*sdot`，
加速度为 `U'*sdot²+U*sddot`，jerk 为 `U''*sdot³+3*U'*sdot*sddot+U*sjerk`。
舵角 `theta(s)`、舵速 `theta'*sdot`、舵加速度 `theta''*sdot²+theta'*sddot`；
轮面速度 `w(s)*sdot`。停车律使用当前段及其后各段的保守界和整个剩余储备，
必须证明在所有准入的 TRACK 点可在**停车限值**内停车；实时采样仅访问固定大小数据。
停车限值即 `SwerveTrajectoryConfiguration` 中的 `max_linear_deceleration`、`max_braking_jerk`
和逐轮 `max_steering_braking_acceleration/jerk`，替换普通的平面加速度、等效 jerk 与转向
加速度/jerk，其余限值不变。接收方须先对所有普通 MOTION/STEER 段核验普通 TRACK 动态上限，
再按停车限值核验可停性和储备；普通减速 REPLACE 也不能借用更大的 STOP 上限。
普通超限使用 `REASON_LIMIT`，不能与 `REASON_STOP_RESERVE` 混淆。
所有段另须满足 `|omega|·|(vx,vy)| ≤ max_centripetal_acceleration`，停车只会使其下降。
该项是地面加速度的转动项上界，不单独证明合成加速度或抗倾覆性能。
授权到期只撤销 TRACK，不会撤销已验证的安全停车储备，也不意味着立即截断到零。

## 激活身份、序号与单槽交接

`activation_session` 是 RT 每次激活新生成的非零 UUID，包括进程重启后的激活；
不得复用上次 UUID。`epoch` 非零、在 session 内单调递增，是取消栅栏，不是配置 revision。
序号在 `(session,epoch)` 内非零、严格递增，无 wrap；耗尽后须停机并重新激活。
配置在同一 session 内不可变，不提供多 revision 事务。

消费顺序：

1. 固定大小头部先校验 session、epoch 与 sequence。旧 session/epoch、零序号、
   `sequence <= last_consumed_sequence` 拒绝，无重规划、无续期、无重放。
2. 当前身份且新序号先推进高水位，再检查 operation、就绪、忙、时间和几何。
   被拒绝的新序号也不能复用。新序号不能给既有命令续期；只能提交完整新 REPLACE。
3. 最多一个在途准入与一个待交接候选；实现可以更严格（已有候选时 BUSY），不排队多版本。
   BUSY 不取消当前有效轨迹，也不自动接受任何后续旧消息。
4. REPLACE 的 `base_active_sequence` 指向**正在执行**的路径；没有活动路径的 HOLDING 为 0。
   不能指向在途/待交接 ID。工作结果始终绑定原 session/epoch/sequence/base/timestamps。
5. worker 完成后重新校验身份、期限、base 和当前可交接状态，才可 STAGED。
   结果在 `replace_from` 到达或之后才完成，按 LATE 拒绝，不能将开始时间改成“现在”。
6. RT 在开始时间到达的周期再次检查身份、base、期限、启用/故障和连续性，才原子切换。
   第一实际采样取原时间轴上的 `s=monotonic_now-bound_start`，不把调度延迟变成时间轴平移。
   边界检查针对原 `replace_from` 的衔接点；不能把晚到的路径作为新首点硬接入。

已 STAGED 不等于已 ACTIVE；回执不等于物理到位。新命令拒绝时继续原轨迹到原授权或正常截止。
一个未知结果只能通过状态 identity 查询，不能把 DDS 可靠传输成功当成已接受。

## STOP、到期、重启和故障

STOP 与 REPLACE 共用命令 topic 与序号序列。生产者应把 REPLACE 专用字段清零、segments 置空；
接收方识别有效身份/序号的 STOP 后忽略这些载荷，不因几何、时间、同步或配置验证阻塞停车。
STOP 不绕过 session/epoch/sequence 的重放检查。

有效 STOP 通过独立有界快通道，在下一 RT 周期：

- 取消在途和待交接的提交资格，不等待 worker 返回；
- 推进 epoch、清新 epoch 的序号高水位；旧 worker 即使随后成功也不能安装；
- 有活动路径则进入共同相位 STOPPING，无路径则保持 HOLDING；重复 STOP 不重启停车曲线；
- 保留原活动 `(active_epoch,active_sequence)` 直到停车完成，清在途/待交接身份；
- 完成停车后清 active，保持连续舵角和零轮速，不自动恢复旧路径。

进入 `track_end_s` 或原始授权期限前一个最大更新周期的停车启动窗口、时钟跳变/同步失效、失能、故障或 lifecycle 退出同样
取消待处理提交并使旧 epoch 失效。硬件保护仍优先；无法可靠继续停车时 FAULT，
不得用伪造零输出/停稳回执掩盖失败。未改变的故障状态不在每周期重复推进 epoch。
STOPPING/FAULT 不接受 REPLACE。解除故障不会恢复旧轨迹；重新就绪后必须从新的状态
身份与真实停稳条件发起完整新路径。重启或重新激活更换 UUID，即使 epoch/sequence 数值碰巧相同也拒绝旧命令。

`last_command_session/last_command_epoch/last_sequence` 标识最近决策的命令，
`last_result/reason` 表达其阶段或拒因；异步旧 worker 结果不得覆盖较新命令决策。
`stop_reason` 独立保留当前/最近停车原因，不被重复包的 REASON_SEQUENCE 覆盖。
`last_consumed_sequence` 只属于当前 epoch，不是 last_sequence 的别名。

## ROS 时间与本机单调期限

跨机必须使用同一个已确认 ROS 时基，确认同步并给出有限非负误差上界。
`trajectory_clock_synchronized=false` 默认禁止 REPLACE，不能通过收到 topic 推断同步。
显式配置 `trajectory_clock_error_bound_s`、`trajectory_handoff_lead_s`（大于误差上界）、
`trajectory_clock_jump_tolerance_s`（>0）；不猜测网络、硬件或时钟默认误差。
未配置/无效配置不准入。STOP 不等待此确认。

接收时成对捕获 ROS `R` 与本机单调 `M`，只绑定一次：

- `start = M + (replace_from - R)`；必须保留配置的 minimum_lead_s。
- `deadline = M + (valid_until - R) - clock_error_bound_s`，保守扣除跨机误差。
- 必须 `deadline - max_update_period_s > start`；到 `now >= deadline - max_update_period_s`
  即撤销 TRACK 并启动停车，不能等到 deadline 才停车；原 valid_until 必须保留供状态追溯。

验证耗时、消息重复、重传与状态发布都不重算/延长这两个值。正常执行还受 track_end_s 限制，
实际先到哪个截止的停车启动窗口就停车；DDS deadline/lifespan 不替代授权截止。
运行期间比较 ROS 增量与单调增量，偏差超过显式 jump tolerance 时取消在途/待交接并停车，
拒收新路径，直到重新确认同步；绝不通过重新平移已接受轨迹来“修复时钟”。
冻结/倒退的仿真时间与大幅正跳同样处理。仅跳变后的新确认、当前 epoch 可建立新映射。

## 状态、配置与恢复

R-OUT-33 在节点存活时以 50 Hz 发布并在状态变化时发布。状态来自一致 RT 快照；
非 RT publisher 汇总 in-flight 标识，RT 不读取 worker 正在写的槽。
`state_sequence` 在 session 内递增，`snapshot_time` 是本快照的真实 ROS 时间。
消费方按 session、递增序号、ROS 时间及本机接收年龄拒绝旧状态；最大年龄 200 ms，
时钟未确认时状态可显示但不能据此发 REPLACE。消失、旧值和缺字段都不是就绪证据。

- `phase`: TRACK / STOPPING / HOLDING / FAULT；HOLDING+staged 表示等待起点，无隐式启动。
- `active_epoch/active_sequence`、`inflight_sequence`、`staged_sequence`: 0 表示不存在，
  inflight/staged 属于当前 epoch。所有身份必须连 session 使用。
- active/staged 原始 replace_from/valid_until 可核对时间轴；不存在时相应时间为零。
- phase_s/rate/acceleration/jerk 是共同相位；两个 remaining_s 非负且仅在 TRACK 有意义。
- `reference_valid` 为真时 body twist/a/j 与逐轮 angle/rate/a/wheel_speed 均有限；
  为假时忽略所有参考数组，不能拿默认零值当物理反馈。wheel_speed 是带符号 m/s。
- `measured_stopped` 只有在有效且新鲜的实际轮速及实际舵速满足显式阈值时为真。
  舵速来自有效硬件观测或至少两帧不同、新鲜的实测角观测；重复/未知/过期均不得证明停稳。
  `stopped_steering_rate` 必须显式正值配置；缺失不能猜硬件阈值。
  HOLDING、reference 为零、末点、STOP_ACCEPTED 都不是物理停稳证据。
- `command_ready` 汇总输入选择、使能/故障、同步/配置/恢复就绪，不是绕过既有 enable 的命令。

配置变更在重新配置并激活时生效。驱动发布保留的配置快照，导航按 activation_session 和非零 configuration_id 匹配。快照提供同一 activation 内不可变的实际模型、普通运动上限、
时钟与停稳配置。模块 x/y/wheel_radius 用米；转向角及其导数用 rad 系；轮面速度/加速度用 m/s 系。
body 线速度/加速度为二维范数界；角速度/加速度为绝对值界。
equivalent jerk 的转动长度尺度是最远模块中心到车体原点距离，不是 wheel_radius。
几何/限值来自 RT 已加载的有效配置；导航读到无效配置则不得规划，不从旧 v1 数组猜缺项。
顶层 clock_error_bound_s 是该同一配置值的当前报告，clock_synchronized 单独表达是否仍确认有效。

导航进程恢复必须先读新鲜状态/配置，获知当前 epoch、高水位、active/staged/inflight 与真实停稳事实。
不得从磁盘重放上次命令或猜 sequence=1。状态不足以重建遗失的完整活动几何时，
先发当前身份的新序号 STOP，等待 HOLDING 且 measured_stopped，再从新 epoch 规划；
不能只用一个参考快照猜活动后缀。多 writer 和自动抢占不属于本协议。

## QoS、升级与验证边界

命令复用 Q_CONTROL：reliable/volatile/keep-last(1)，deadline/lifespan 500 ms；
不使用双臂滚动的 best-effort 命令 profile。只保留最新消息意味着上层不能依靠 DDS 队列做事务；
没有回执时应观察状态或发新序号 STOP，不能靠重复 REPLACE 续期。
STOP 同样不保证网络永不丢失，因此原始授权到期的独立 RT 停车仍必须成立。
状态复用 Q_ROLLING_STATE：reliable/volatile/keep-last(5)，deadline100ms/lifespan200ms。
重复发送未改变的命令可传输层重试，但应用层不得重新消费或续期。

发布前由 Navigation 与 RT-Control 接口负责人评审；两端采用同一个不可变接口 SHA，
完成离线合同/执行器/数学测试与 ROS 2 IDL 生成构建后再单独批准 smoke test、部署或硬件操作。
默认 velocity 配置保持不变；启用 trajectory 必须显式部署新配置，停用后才能改输入模式。
回滚先停车、失能/停用，再原子恢复两端已确认 SHA 与 velocity 配置，不在运动中切回 N-04。
本地提案不授予任何发布、提交、推送、部署或硬件权限。

验证直接针对生成的 ROS IDL 类型与生产 C++ worker/执行器，覆盖几何证明、取消与并发交接；
不以另写的 Python 状态机或源码字符串匹配作为执行行为证据。硬件停稳仍须另行授权验证。
生成视图由集成负责人执行 `python3 tools/gen_domain_views.py --master-table contract/interface-table.md`；
不得手改生成表。接口生成与静态校验不代表 Navigation 消费者适配、驱动部署或实机验证完成。

集成交付至少覆盖：普通线加速度、车体 jerk、舵加速度、舵 jerk 分别超过普通上限但低于
STOP 上限且储备充足时仍拒绝；合法 STOP 可用独立制动能力；轨迹模式健康实测反馈不因
旧速度 ready=false 而失效；首次/中断观测不证明停稳。双方还应保存完全相同的段系数、
时长、首点边界、模块几何、限值及储备，重放两侧准入结果，不能只记录目标速度和耗时。
