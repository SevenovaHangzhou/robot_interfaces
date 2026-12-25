# 舵轮时间轴 P1 与全身 Rolling 联调契约

底盘基线见 [ELECTRI-295](https://linear.app/sevenova/issue/ELECTRI-295) 和 [robot_driver#431](https://github.com/SevenovaHangzhou/robot_driver/issues/431)，全身控制器见 [robot_driver#452](https://github.com/SevenovaHangzhou/robot_driver/issues/452)。本候选配套 `contract/endpoints.yaml` 与 IDL，正式发布前须完成 RT-Control、Motion、Navigation 联调和负责人确认。

## 端点与控制模式

| Endpoint | 类型 | 方向 | QoS |
| --- | --- | --- | --- |
| N-08 `/rt/rolling/base/command` | `robot_navigation_interfaces/msg/SwerveTrajectoryCommand` | Navigation → RT-Control | Q_CONTROL |
| R-OUT-33 `/rt/rolling/base/state` | `robot_rt_control_interfaces/msg/SwerveTrajectoryStateV2` | RT-Control → Navigation | Q_ROLLING_STATE |
| R-OUT-33C `/rt/rolling/base/configuration` | `robot_rt_control_interfaces/msg/SwerveTrajectoryConfigurationSnapshot` | RT-Control → Navigation、Motion | Q_LATCHED |
| M-09 `/rt/rolling/upper/command` | `robot_motion_interfaces/msg/RollingJointTargetBatch` | Motion → RT-Control | Q_ROLLING_COMMAND |
| R-OUT-07 `/rt/rolling/upper/state` | `robot_rt_control_interfaces/msg/RollingJointControlState` | RT-Control → Motion | Q_ROLLING_STATE |
| M-10 `/rt/rolling/whole_body/command` | `robot_motion_interfaces/msg/WholeBodyRollingCommand` | Motion → RT-Control | Q_CONTROL |
| R-OUT-34 `/rt/rolling/whole_body/state` | `robot_rt_control_interfaces/msg/WholeBodyRollingState` | RT-Control → Motion | Q_ROLLING_STATE |
| R-IN-26 `/rt/rolling/authority` | `robot_rt_control_interfaces/srv/ManageRollingAuthority` | Motion、Navigation 调用 RT-Control | Q_DEFAULT |
| R-IN-27 `/rt/rolling/upper/query_state` | `control_msgs/srv/QueryTrajectoryState` | Motion 调用 RT-Control | Q_DEFAULT |

独立底盘命令和状态各有一个授权生产者。独立控制器配置时显式选择 `command_mode=trajectory`；默认 velocity 不变，两种命令输入互斥。改变模式须失活、配置、重新激活。trajectory 仍受已有使能、生命周期、故障保护及 VELOCITY_READY 约束，转向 CSP、行走 CSV 不变，不使用 FJT 或 N-07 的增强旋转限值。

trajectory 模式不创建、不发布 R-OUT-31/31C 旧 91 字段执行状态；velocity 模式保留原布局。R-OUT-32 `/rt_control/chassis/joint_states` 保留实测反馈，不能用参考速度或零值伪造未知舵速。

所有逐轮数据按物理 module1..4 顺序，不得换成 FL/FR 别名或重排。单次请求最多 16 段，合并后的本地映像另有容量检查。

## 几何、包络与责任边界

REPLACE 下发完整的新后缀和停车储备。`segments` 长度 1..16，每段 `duration_s` 有限且为正。`track_end_s` 相对于本次 `replace_from`，限制正常跟踪。接收方合并时可缩短旧段的可见区间，必须保留原始归一化时长、系数和分支，不补段、不重定时。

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

同请求内相邻段按 SI 单位逐分量比较，车体速度、舵角、舵速及带符号轮速绝对容差 1e-4，车体加速度和舵加速度 1e-3。jerk 可有有限阶跃。零轮速不使用伪造 epsilon，不逐轮翻转 pi 或重选符号。

## 全身控制器的任务交接

R-IN-26 的 QUERY 返回两侧授权。申请、交还都携带当前激活 UUID、非零请求 UUID 和受影响槽位的预期代次，未涉及槽位填零。响应超时先 QUERY 并核对 `last_change_request_id`，不可推断授权成功。服务与命令发布者必须绑定到同一可信实例，公开代次不能证明身份。Navigation 仅持 BASE，Motion 持 UPPER 或一次取得 WHOLE_BODY；两份独立授权不能拼成全身授权。任务完成不自动交还。

- M-09 首包通过 R-IN-27 的零时间查询取得 15 轴保持指令，核对查询前后会话、代次、激活编号和已消费序号。失败时不发包。R-OUT-07 的 `epoch` 是激活编号，序号跨轨迹递增，不能替代 R-OUT-34 的运动轮次。
- M-10 以 R-OUT-34 的 `activation_session`、`generation`、`epoch` 和新 `sequence` 标识请求。用 `activation_session`、`configuration_id`、`limits_version` 匹配 R-OUT-33C。REPLACE 以已安装的共同版本填写 `base_revision`，共用 ROS `replace_from`。首包必须同时提供 M-09 的 15 轴点和 N-08 的底盘段；后续可保留已安装的 final 侧，仍置其 final 标志，载荷清空，省略底盘时两个底盘标量置零。不能同时省略两侧。
- 两侧共同安装或共同保留旧版本。以回执中的原始会话、持权代次、运动轮次和序号匹配请求，`STAGED` 不等于 `INSTALLED`。STOP 以原任务身份和新序号优先处理，不带轨迹。保护停车联动另一侧，正常结束不联动。`STOP_ACCEPTED` 不代表停稳。
- R-OUT-34 的 `terminal_*` 保留最近结束的全身轮次，不能用当前版本清零代替终态。交接前分别检查任务终态、双方保持、实测停稳和业务到位，再按原授权范围一次释放。超时或状态不确定时不自动接管、不重放运动。

## 底盘会话、同步准入和交接

整机模式下，N-08 发送方先经 R-IN-26 获得 BASE，确认 `authority_required` 为真、状态中的 `generation` 等于自己的非零持权代次。REPLACE 与 STOP 均携带授权代次。交还或重新申请时清除未确认编辑及旧输入，拒绝上一代次的迟到包。M-09 使用同一规则绑定 UPPER，M-10 使用原子取得的 WHOLE_BODY 代次。独立调试控制器保留零代次，禁止将零代次消息投入整机模式。会话和代次只能用于匹配，身份由部署侧提供可信绑定。

每次激活产生新的非零 activation_session UUID，epoch 为会话内非零递增取消栅栏。sequence 在同一 session/epoch 内非零且严格递增，不能回绕。沿用消费高水位：当前身份的新序号在载荷校验前被消费，被拒绝后也不能复用；重复命令不能重启或续期。

单写者同时最多一笔未确认安装的 REPLACE。电控串行回调同步准入并发布完整映像。只有上一笔尚待实时端安装裁决时返回 BUSY，已安装的未来交接不阻止下一次替换。STOP 始终可抢占。交接起点距离准入时刻须在 minimum_lead_s 至 750 ms 之间，含两端，超出上界拒绝 HORIZON。合并后段容量不足拒绝 CAPACITY，不挤掉保留前缀。

REPLACE 检查会话、epoch、sequence、同步标志、交接提前量、limits_version、段数与数值、实时状态新鲜度和状态、实测停稳、外部包络、连续性与停车余量。`base_revision` 必须等于当前 `timeline_revision`，新 epoch 为 0。保留 T=`replace_from` 之前的参考，替换从 T 开始的全部后缀。前驱由已安装映像在 T 左侧的实际所属段确定。相同 T 时覆盖旧起点。发布前和 RT 安装时复核 epoch、版本、状态与时刻，过期不得安装。

`limits_version` 从实时状态/配置快照原样回填。电控对几何与全部 Limits 按固定字段顺序、小端 double 字节计算 FNV-1a 64 位值；配置时计算一次。消费者不自行推导或替代该值，升级限值或协调库时双方核对。

交接相位先以 ROS 整数纳秒相减再换算为秒。有前驱时 T 加交接余量必须早于既有映像跟踪截止。不连续 REPLACE 直接拒绝，不自动插入过渡。例：A 正执行，B@280 ms、C@500 ms 已安装。D@380 ms 使用 C 的版本号，按 B 的参考接续。D 安装后 C 永久失效。

已批准交接容差：舵角 1e-6 rad，舵速 1e-6 rad/s，舵加速度 1e-5 rad/s²；底盘线速度/角速度 1e-6（对应 SI 单位），底盘加速度 1e-5，轮面速度 1e-6 m/s。

HOLDING 出发使用电控发布的**参考舵角**，不是实测舵角；新起点舵速、舵加速度、底盘速度及轮速在容差内为零。`measured_stopped` 只在准入时检查；待生效轨迹激活时不因停稳阈值抖动取消。导航仅使用电控 measured_stopped 判断停稳，不保留一套竞争阈值。

`RESULT_STAGED=2` 只表示已发布。RT 安装成功后 `timeline_revision` 取该 REPLACE 的 sequence，回执 `RESULT_INSTALLED=7`。同会话同 epoch 的版本匹配即可继续发送。`active_sequence` 与 `active_replace_from` 表示实际执行者，`staged_sequence` 与 `staged_replace_from` 只表示最近一次已安装的未来交接，无则为零。自然交接不改变版本。相位相对于执行者的原始起点，`track_remaining_s` 表示整条映像剩余跟踪时间。

准入失败为 `RESULT_REJECTED`，已发布但安装失败为 `RESULT_CANCELED=6`。两者均不修改原映像，序号依旧被消费。合法后缀覆盖无需逐条取消历史回执。只更新匹配同一会话、epoch、sequence 和内部发布代次的回执。被拒时导航舍弃未确认编辑，保留已确认计划。回执丢失按版本恢复，超时或无法恢复时发新序号 STOP 并等待确认停稳。

## 时间与停车

首笔有效 REPLACE 在非实时准入侧配对读取一次 `(ros0, steady0)`，并将该锚点随候选映像提交。RT 安装成功后，整条已安装时间轴继续使用这个固定映射。每个控制周期只读取本机 `steady_clock`，按
`plan_now = ros0 + (steady_now - steady0)` 推进 ROS 计划坐标。后续 REPLACE 沿用已安装锚点，候选被拒、覆盖、裁剪或自然交接都不能重建锚点。STOP 或故障推进 epoch，停车完成后下一条首批轨迹才重新建立锚点。

`replace_from`、`active_replace_from`、`staged_replace_from` 仍是 ROS 计划坐标，`snapshot_time` 仍是本拍真实 ROS 反馈时间戳。`phase_s` 是 RT 根据固定锚点和 steady 样本得到的当前执行者相位，导航不得用 `snapshot_time` 反推执行相位。`clock_synchronized` 只表达激活配置已确认，不能被解释成每拍重新测量的 ROS/steady 偏移。

新 REPLACE 同时检查发送方 ROS 提前量和固定锚点换算后的计划提前量，两者都须在 minimum_lead_s 至 750 ms 之间，差异不得超过 `clock_jump_tolerance_s`。不一致时拒绝当前编辑并返回 `REASON_CLOCK_JUMP`，保持已安装计划继续执行。该检查只发生在收到新 REPLACE 时，不会因 ROS 校时、前跳或回拨让已有 TRACK 自动停车。STOP 不经过这项时间检查，仍优先于同拍安装和交接。

`max_update_period_s` 只判断控制周期是否有效，不兼作提前停车余量。P0 批准的 `trajectory_handoff_margin_s=0.002 s` 独立用于耗尽停车与交接余量，minimum_lead 当前 0.2 s，须经目标机测时才调整。

TRACK 相位按固定锚点映射后的 ROS 整数纳秒坐标推进，`phase + handoff_margin >= track_end_s` 开始协调停车。STOPPING 按 steady 时间计时。所有轮共用一个相位，STOP 不重新优化路径、不逐轮独立刹车。普通 TRACK 使用普通限值，停车使用独立制动限值和剩余段包络。

- STOP、轨迹耗尽、TRACK 采样超出包络或参考限值：开始协调停车；不可行则 FAULT/立即停止。激活配置未确认时不接受普通 REPLACE。
- 反馈不健康、steady 时间倒退、舵角跟踪偏差超限、停车储备不足：立即停止。ROS 时间回拨或校时不改变已有 TRACK 的执行相位。
- 同拍 STOP 优先于安装和交接。开始停车或进入 FAULT 时推进 epoch、清零版本，取消所有后续普通交接。停车按冻结映像的等效弧长推进，可经过原已安装接缝，转舵停车不进入行驶段。旧 epoch 不能复活。
- STOPPING 到达时长后 HOLDING，清活动轨迹，保持参考舵角与零轮速；FAULT 恢复不自动恢复旧轨迹。

STOP 与 REPLACE 共用 topic、会话和序号。STOP 的 REPLACE 专用字段清零、segments 为空；身份/序号合法后只设置原子 STOP 请求，不执行几何、限值版本或同步准入。回执为 STOP_ACCEPTED，不等同于实际停稳。STOP 与同步 REPLACE 共用串行回调，准入最坏耗时须记录。

TRACK 监测当前段舵角、舵角三阶导数、轮速/轮加速度、底盘平移速度与角速度；容许相对 1e-9 加绝对 1e-12 舍入余量。STOPPING 不做 TRACK 包络检查，但保留舵角范围和轮速上限保护。硬件保护始终优先。

## 状态、详情和固定配置

R-OUT-33 的 `whole_body_active` 在持有 WHOLE_BODY 授权、存在待安装全身候选或全身执行尚未退出时为真，覆盖首包前、单侧完成、联动停车和终态后尚未交还的间隙。独立底盘控制器始终置为 false。标志清除不等于取得 BASE，导航仍须通过 R-IN-26 核对授权。

全身占用期间 `command_ready=false`。`timeline_revision`、`active_sequence`、`staged_sequence` 与相位仍反映底盘执行情况。`last_command_*`、`last_sequence`、`last_consumed_sequence`、`last_result` 和拒绝详情只对应 N-08。导航清除在途规划和输入，停止发送 N-08 命令，不能将同号版本解释成导航的安装回执。恢复后重新核对会话、配置、停稳和新输入。独立执行时无法恢复已安装几何仍按原规则请求停车。整机急停链路保持独立。

轨迹状态、底盘关节反馈与底盘里程计共用 100 Hz 发布节拍，使用同一控制周期的 ROS 时间戳；配置仍按激活发布。状态使用一致快照，snapshot_time 为真实 ROS 时间，state_sequence 在会话内递增。最大年龄 200 ms，消费者拒绝旧会话、倒退序号和陈旧状态。command_ready 不绕过使能/故障/同步检查。

配置在每次激活时发布且保持；导航只使用 activation_session、非零 configuration_id、limits_version 均与状态匹配的快照。模型、普通/制动限值、观测和停稳阈值来自实际有效配置，不能从旧 91 字段状态猜缺项。

reference_valid 为真时参考各值有限；为假时不能把默认零值当测量反馈。measured_stopped 只来自新鲜有效轮速及可信实测舵速；未知、重复或陈旧观测不能证明停稳。HOLDING、末点、零参考、STOP_ACCEPTED 均不构成实测停稳证据。

新增原因（旧常量值不变）：NOT_STOPPED=21、LIMITS_VERSION=22、ENVELOPE_MISMATCH=23、LATE_LEAD=24、LATE_HANDOFF=25；BUSY 复用原值 5。ENVELOPE_MISMATCH 可作为运行时停车原因；其他原因表达对应准入拒绝。

拒绝详情：`reject_segment` 为 0..15 段索引，无对应段时为 REJECT_SEGMENT_NONE=255；`reject_quantity` 标识物理量，`reject_value/reject_limit` 是实际值与限值，单位与该物理量一致。NONE 时两个值为零。STOP_RESERVE 使用秒；CONTINUITY 拒绝尽量用具体物理量标识，value 为最大绝对偏差、limit 为对应容差，不能混用不同单位比较数值大小。`QUANTITY_CONTINUITY` 作为无具体物理量详情时的通用标识，不赋予混合单位。

移除 P0 恒零状态字段 inflight_sequence、clock_error_bound_s、active_valid_until、staged_valid_until、authorization_remaining_s，配置中的 clock_error_bound_s 仍为零。旧 VALIDATING 和 ACTIVATED 常量不再使用。容量拒因为 26，时域拒因为 27。

## QoS、迁移与回滚

N-08 和 M-10 使用 Q_CONTROL：reliable/volatile/keep-last(1)，deadline/lifespan 500 ms。M-09 使用 Q_ROLLING_COMMAND：best-effort/volatile/keep-last(1)，deadline/lifespan 100 ms。状态 Q_ROLLING_STATE：reliable/volatile/keep-last(5)，deadline 100 ms、lifespan 200 ms。配置 Q_LATCHED。DDS 接收不等于准入接受，重发不能复用已消费序号。进程恢复先读新鲜会话、状态和配置；无法重建活动几何时发新序号 STOP，等待 HOLDING 且 measured_stopped 后重新规划。

P0 的 `base_active_sequence` 和等待激活的回执语义由安装版本取代，原入口布局破坏性变更。Navigation、RT-Control 及轨迹测试/Gazebo 消费者必须同时采用同一完整接口 SHA，重编消息和 typesupport。混跑可能导致 STOP 失联，禁止混跑。

发布前双方完成消费者修改、离线测试和全包构建，核对协调库源码锁。经负责人批准后停稳、失能停用，在同一窗口原子切换并做 smoke test。失败时整体恢复接口 `6cef8778fee3e8bff2bc6a4b14c832f909ac4c47`、电控 `1c7e1caa2e5f3efd3d8998703a2180e067c1268e`、导航 `aac15fac15d25ecd8b9504c72bcfd6bf823a9768` 及其匹配配置。现场操作由负责人和操作台安排。

全身联调候选不等于正式发布。五个旧话题不提供兼容转发；RT-Control、Motion、Navigation、Rolling 客户端、仿真及回放工具必须按同一完整接口 SHA 联编，核对命令、回执、停稳与交还。各方确认后才可安排同窗切换。联调回退须恢复切换前记录的整套接口、各端程序与配置；上面的 P0 回退组合仅适用于原底盘试验，不适用于全身。禁止保留旧授权或重放旧命令。
