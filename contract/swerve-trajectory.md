# 舵轮共同相位轨迹 P0 契约

本契约配套 `contract/endpoints.yaml` 与 IDL，是未发布的 P0 候选；本地接口构建不代表执行器、导航消费者或实机验证已完成。决策与验收见 [ELECTRI-281](https://linear.app/sevenova/issue/ELECTRI-281) 和 [robot_driver#406](https://github.com/SevenovaHangzhou/robot_driver/issues/406)。接口仓库禁用了 Issues，使用该互链任务承载本次设计。

## 端点与控制模式

| Endpoint | 类型 | 方向 | QoS |
| --- | --- | --- | --- |
| N-08 `/rt/base/trajectory/command` | `robot_navigation_interfaces/msg/SwerveTrajectoryCommand` | Navigation → RT-Control | Q_CONTROL |
| R-OUT-33 `/rt/base/trajectory/state` | `robot_rt_control_interfaces/msg/SwerveTrajectoryStateV2` | RT-Control → Navigation | Q_ROLLING_STATE |
| R-OUT-33C `/rt/base/trajectory/configuration` | `robot_rt_control_interfaces/msg/SwerveTrajectoryConfigurationSnapshot` | RT-Control → Navigation | Q_LATCHED |

命令和状态各有一个授权生产者。配置时显式选择 `command_mode=trajectory`；默认 velocity 不变，两种命令输入互斥。改变模式须失活、配置、重新激活。trajectory 仍受已有使能、生命周期、故障保护及 VELOCITY_READY 约束，转向 CSP、行走 CSV 不变，不使用 FJT 或 N-07 的增强旋转限值。

trajectory 模式不创建、不发布 R-OUT-31/31C 旧 91 字段执行状态；velocity 模式保留原布局。R-OUT-32 `/rt_control/chassis/joint_states` 保留实测反馈，不能用参考速度或零值伪造未知舵速。

所有逐轮数据按物理 module1..4 顺序；不得换成 FL/FR 别名或重排。所有序列有界，轨迹容量为 16 段。

## 几何、包络与责任边界

REPLACE 下发完整不可变几何和停车储备。`segments` 长度 1..16，每段 `duration_s` 有限且为正；`track_end_s` 是正常跟踪截止，必须留出由停车律验证的储备。接收方不得补段、裁剪、重定时或自行改变分支。

段内 `u=(s-segment_start_s)/duration_s`，vx/vy/omega 的六项系数按 u 升幂排列；坐标为 base_footprint，x 向前、y 向左、z 向上，yaw 逆时针为正。线速度系数 m/s，角速度系数 rad/s；对 s 求导时须含对应 duration 的倒数幂。

`MOTION` 段的舵角多项式系数全为零，由中心轮模型 `(vx-omega*y_i, vy+omega*x_i)` 确定舵角与带符号轮面速度。`STEER` 段的车体多项式全为零，每轮按 `theta_i(u)=Σ steering_coefficients[6*i+k]*u^k` 转舵，无轮面滚动。段首 steering_angle/rate/acceleration 是连续分支和对 s 的导数，单位 rad、rad/s、rad/s²。

每段新增 `SwerveSegmentBounds bounds`，对应完整 `ReferenceBounds` 的 38 个 double：

| 字段 | 内容 |
| --- | --- |
| steering_min_angle / steering_max_angle | 每轮舵角区间，rad |
| steering_derivative_bounds | 每轮连续三项：舵速、舵加速度、舵 jerk 幅值，rad/sⁿ |
| wheel_derivative_bounds | 每轮连续两项：轮面速度、加速度幅值，m/sⁿ |
| planar / angular / equivalent | 各三项速度、加速度、jerk 范数或幅值 |
| centripetal | `|omega| * |planar velocity|`，m/s² |

所有值有限，幅值非负，最小舵角不大于最大舵角。equivalent 采用最远模块中心半径，不是轮半径。

**导航对最终下发请求运行完整 `admit_trajectory()`**，从同一份通过准入的 `Trajectory.segments[i].envelope` 填写对应 bounds。准入后不可修改请求而沿用旧包络；arc/turn 等分支也必须认证最终实际下发请求。

**电控不重复区间包络计算**：准备多项式与分支，复核外部包络的有限性、舵角范围、普通 TRACK 限值、制动可行性、段间接缝和整体停车储备。包络正确性由导航负责，电控负责限值复核、协调停车及运行时监测。双方协调库源码须按提交和逐文件哈希一致，并同步升级。

段间车体速度/加速度及舵角/舵速/舵加速度连续，jerk 可有有限阶跃。零轮速不使用伪造 epsilon，不逐轮翻转 pi 或重选符号。

## 会话、同步准入和交接

每次激活产生新的非零 activation_session UUID，epoch 为会话内非零递增取消栅栏。sequence 在同一 session/epoch 内非零且严格递增，不能回绕。沿用消费高水位：当前身份的新序号在载荷校验前被消费，被拒绝后也不能复用；重复命令不能重启或续期。

P0 在现有串行非实时回调中同步准入，无新 worker 或实时线程。非实时侧组装一个包含当前轨迹、待生效轨迹及包络的定长映像，经三槽最新值交换发布给 1 kHz 执行器。最多一个待生效轨迹：已有待生效时新的 REPLACE 返回 BUSY，绝不覆盖。

REPLACE 检查会话、epoch、sequence、同步标志、交接提前量、limits_version、段数与数值、实时状态新鲜度和状态、实测停稳、外部包络、连续性与停车余量。`base_active_sequence` 指向当前活动轨迹；HOLDING 无活动轨迹时为零。发布前重读实时 epoch、状态、当前序号与是否待生效；与准入所用快照不同则 NOT_READY，不发布。

`limits_version` 从实时状态/配置快照原样回填。电控对几何与全部 Limits 按固定字段顺序、小端 double 字节计算 FNV-1a 64 位值；配置时计算一次。消费者不自行推导或替代该值，升级限值或协调库时双方核对。

TRACK 交接相位为 ROS 纳秒整数 `replace_from - active_start` 相减后再乘 1e-9。交接点须满足 `handoff_phase + trajectory_handoff_margin_s < active.track_end_s`，不连续 REPLACE 直接拒绝，不自动插入过渡。

已批准交接容差：舵角 1e-6 rad，舵速 1e-6 rad/s，舵加速度 1e-5 rad/s²；底盘线速度/角速度 1e-6（对应 SI 单位），底盘加速度 1e-5，轮面速度 1e-6 m/s。

HOLDING 出发使用电控发布的**参考舵角**，不是实测舵角；新起点舵速、舵加速度、底盘速度及轮速在容差内为零。`measured_stopped` 只在准入时检查；待生效轨迹激活时不因停稳阈值抖动取消。导航仅使用电控 measured_stopped 判断停稳，不保留一套竞争阈值。

准入接受沿用 `RESULT_STAGED=2`，表示映像已发布；实际激活以 active_sequence 和 `RESULT_ACTIVATED=3` 为准。实时侧核对映像当前轨迹身份，不一致为内部不变量故障；待生效部分仅在 epoch、状态、未来起点及空待生效槽条件满足时接受。

准入前拒绝为 `RESULT_REJECTED`；已发布但未激活即失效为 `RESULT_CANCELED=6`，reason 区分 LATE、CLOCK_JUMP、STOP_REQUESTED、TRACK_END、EPOCH、FAULT 等。只更新匹配同一会话、epoch、sequence 和内部发布代次的回执。已激活命令停车后不回退到 STAGED。状态只保留最近命令，旧候选取消不得覆盖较新拒绝或 STOP_ACCEPTED；此时通过 staged_sequence 清零、epoch 和 stop_reason 判断取消。

## 时间与停车

命令删除 `valid_until`。P0 无独立授权到期时间，不将 ROS 起点换算成可续期的单调期限。时钟检测只保留：同步标志、`replace_from - ros_now >= minimum_lead_s` 和相对激活基线 `ros_now - steady_now` 的累计漂移；超过 jump tolerance 后失效并保持到重新激活。默认同步标志为 false；不要求 `trajectory_clock_error_bound_s`。

`max_update_period_s` 只判断控制周期是否有效，不兼作提前停车余量。P0 批准的 `trajectory_handoff_margin_s=0.002 s` 独立用于耗尽停车与交接余量，minimum_lead 当前 0.2 s，须经目标机测时才调整。

TRACK 相位按 ROS 整数时间差计算；`phase + handoff_margin >= track_end_s` 开始协调停车。STOPPING 按 steady 时间计时。所有轮共用一个相位，STOP 不重新优化路径、不逐轮独立刹车。普通 TRACK 使用普通限值；停车使用独立制动限值和剩余段包络。

- STOP、轨迹耗尽、同步失效或时钟前跳、TRACK 采样超出包络或参考限值：开始协调停车；不可行则 FAULT/立即停止。
- 反馈不健康、ROS 时间倒退、舵角跟踪偏差超限、停车储备不足：立即停止。
- 开始停车或进入 FAULT 时推进 epoch，丢弃待生效轨迹；旧 epoch 不能复活。
- STOPPING 到达时长后 HOLDING，清活动轨迹，保持参考舵角与零轮速；FAULT 恢复不自动恢复旧轨迹。

STOP 与 REPLACE 共用 topic、会话和序号。STOP 的 REPLACE 专用字段清零、segments 为空；身份/序号合法后只设置原子 STOP 请求，不执行几何、限值版本或同步准入。回执为 STOP_ACCEPTED，不等同于实际停稳。STOP 与同步 REPLACE 共用串行回调，准入最坏耗时须记录。

TRACK 监测当前段舵角、舵角三阶导数、轮速/轮加速度、底盘平移速度与角速度；容许相对 1e-9 加绝对 1e-12 舍入余量。STOPPING 不做 TRACK 包络检查，但保留舵角范围和轮速上限保护。硬件保护始终优先。

## 状态、详情和固定配置

轨迹状态、底盘关节反馈与底盘里程计共用 100 Hz 发布节拍，使用同一控制周期的 ROS 时间戳；配置仍按激活发布。状态使用一致快照，snapshot_time 为真实 ROS 时间，state_sequence 在会话内递增。最大年龄 200 ms，消费者拒绝旧会话、倒退序号和陈旧状态。command_ready 不绕过使能/故障/同步检查。

配置在每次激活时发布且保持；导航只使用 activation_session、非零 configuration_id、limits_version 均与状态匹配的快照。模型、普通/制动限值、观测和停稳阈值来自实际有效配置，不能从旧 91 字段状态猜缺项。

reference_valid 为真时参考各值有限；为假时不能把默认零值当测量反馈。measured_stopped 只来自新鲜有效轮速及可信实测舵速；未知、重复或陈旧观测不能证明停稳。HOLDING、末点、零参考、STOP_ACCEPTED 均不构成实测停稳证据。

新增原因（旧常量值不变）：NOT_STOPPED=21、LIMITS_VERSION=22、ENVELOPE_MISMATCH=23、LATE_LEAD=24、LATE_HANDOFF=25；BUSY 复用原值 5。ENVELOPE_MISMATCH 可作为运行时停车原因；其他原因表达对应准入拒绝。

拒绝详情：`reject_segment` 为 0..15 段索引，无对应段时为 REJECT_SEGMENT_NONE=255；`reject_quantity` 标识物理量，`reject_value/reject_limit` 是实际值与限值，单位与该物理量一致。NONE 时两个值为零。STOP_RESERVE 使用秒；CONTINUITY 拒绝尽量用具体物理量标识，value 为最大绝对偏差、limit 为对应容差，不能混用不同单位比较数值大小。`QUANTITY_CONTINUITY` 作为无具体物理量详情时的通用标识，不赋予混合单位。

P0 保留但固定为零的 V2 字段：inflight_sequence、clock_error_bound_s、active_valid_until、staged_valid_until、authorization_remaining_s；配置中的 clock_error_bound_s 同样为零，不参与准入。这些保留字段不恢复 worker、授权期限或时钟误差上界机制。旧 SwerveTrajectoryState 类型不用于当前端点，其定义保留用于已有记录，不与 V2 混用。

## QoS、迁移与回滚

命令 Q_CONTROL：reliable/volatile/keep-last(1)，deadline/lifespan 500 ms。状态 Q_ROLLING_STATE：reliable/volatile/keep-last(5)，deadline 100 ms、lifespan 200 ms。配置 Q_LATCHED。DDS 接收不等于准入接受，重发不能复用已消费序号。进程恢复先读新鲜会话、状态和配置；无法重建活动几何时发新序号 STOP，等待 HOLDING 且 measured_stopped 后重新规划。

本次删除命令字段并改变嵌套消息布局，是破坏性契约变更。Navigation、RT-Control 及轨迹测试/Gazebo 消费者必须同时采用包含本变更的同一完整接口 SHA，重编消息和 typesupport；未同窗升级可能发生类型不匹配、话题不通。不得长期混用新旧 SHA。

发布顺序：双方完成消费者修改、离线测试和全包构建，核对协调库源码锁；经负责人批准后停稳、失能/停用，再在同一窗口原子切换接口和两端实现并做 smoke test。失败时两端共同回滚至 C0 基线 `250a91b` 及相匹配的旧实现/配置；不得只回滚某个消息包或导航二进制。现场操作均由负责人和操作台安排。

当前仅本地实现与验证；未推送、未开 PR、未发布、未部署、未实机验证。15 轴 Rolling 与本次主线其他接口保持原行为。
