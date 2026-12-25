<!-- 本文由 tools/gen_domain_views.py 从 contract/endpoints.yaml 生成，请勿手工编辑 -->

# RT-Control 域接口视图

> 契约版本：2.0.0
> 事实源：`contract/endpoints.yaml`
> Wire schema：本仓库对应的 `robot_*_interfaces` IDL

本文只列 RT-Control 域**提供**与**消费**的跨域 endpoint，用于分域阅读。
语义约束、成功判定、重试规则和错误码以权威契约为准，本文不重复。

## 本域提供（51 条）

| ID | ROS 名称 | 形式 | 类型 | 消费方 | 约束 |
| --- | --- | --- | --- | --- | --- |
| R-IN-02 | `/rt/arms/follow_joint_trajectory` | Action | `control_msgs/action/FollowJointTrajectory` | Motion | ROS 标准类型；三代双七轴加升降：right_joint1..7、left_joint1..7、updown，完整 15 轴，按 joint_names 匹配、顺序不限；allow_partial_joints_goal=false |
| R-IN-02L | `/rt/arms/left/follow_joint_trajectory` | Action | `control_msgs/action/FollowJointTrajectory` | Motion | ROS 标准类型 |
| R-IN-02R | `/rt/arms/right/follow_joint_trajectory` | Action | `control_msgs/action/FollowJointTrajectory` | Motion | ROS 标准类型 |
| R-IN-22 | `/rt/arms/joint_trajectory` | Topic | `trajectory_msgs/msg/JointTrajectory` | Motion | Q_CONTROL；ROS 标准类型；流式下发（遥操作、视觉伺服、在线重规划）；与 R-IN-02 同一控制器，新消息替换尚未执行的轨迹；断流后保持最后目标 |
| R-IN-22L | `/rt/arms/left/joint_trajectory` | Topic | `trajectory_msgs/msg/JointTrajectory` | Motion | Q_CONTROL；ROS 标准类型 |
| R-IN-22R | `/rt/arms/right/joint_trajectory` | Topic | `trajectory_msgs/msg/JointTrajectory` | Motion | Q_CONTROL；ROS 标准类型 |
| R-IN-21 | `/rt/run_self_check` | Service | `std_srvs/srv/Trigger` | 外部/本地入口 | ROS 标准类型 |
| R-IN-04 | `/rt/vacuum/pump/set_enabled` | Service | `robot_rt_control_interfaces/srv/SetEnabled` | Autonomy | — |
| R-IN-05L | `/rt/vacuum/left_valve/set_enabled` | Service | `robot_rt_control_interfaces/srv/SetEnabled` | Motion、Autonomy | — |
| R-IN-05R | `/rt/vacuum/right_valve/set_enabled` | Service | `robot_rt_control_interfaces/srv/SetEnabled` | Motion、Autonomy | — |
| R-IN-06 | `/rt/arms/set_control_mode` | Service | `robot_rt_control_interfaces/srv/SetJointControlMode` | Motion | — |
| R-IN-26 | `/rt/rolling/authority` | Service | `robot_rt_control_interfaces/srv/ManageRollingAuthority` | Motion、Navigation | RT-Control 串行裁决上肢与底盘的任务级控制权。查询返回同一快照。 |
| R-IN-27 | `/rt/rolling/upper/query_state` | Service | `control_msgs/srv/QueryTrajectoryState` | Motion | ROS 标准类型；查询当前 15 轴保持指令，供 M-09 首包拼接。实测位置和业务到位仍由 Motion 单独确认。 |
| R-IN-23 | `/rt/base/set_control_mode` | Service | `robot_rt_control_interfaces/srv/SetJointControlMode` | Motion | — |
| R-IN-24 | `/rt/base/follow_joint_trajectory` | Action | `control_msgs/action/FollowJointTrajectory` | Motion | ROS 标准类型；底盘 8 个轮关节 steer1..4_joint、wheel1..4_joint；行走轮为连续关节，位置为累计转角；allow_partial_joints_goal=false |
| R-IN-25 | `/rt/base/joint_trajectory` | Topic | `trajectory_msgs/msg/JointTrajectory` | Motion | Q_CONTROL；ROS 标准类型；流式下发；与 R-IN-24 同一控制器，新消息替换尚未执行的轨迹；断流后保持最后目标 |
| R-IN-12 | `/rt/led/set_rgbw` | Service | `robot_rt_control_interfaces/srv/SetLedRgbw` | Autonomy | — |
| R-IN-16 | `/rt/head/move` | Action | `robot_rt_control_interfaces/action/MoveHead` | Perception | — |
| R-OUT-01 | `/tf` | Topic | `tf2_msgs/msg/TFMessage` | Perception、Motion、Navigation、Autonomy | ROS 标准类型；robot_state_publisher 发布本体动态 TF |
| R-OUT-01S | `/tf_static` | Topic | `tf2_msgs/msg/TFMessage` | Perception、Motion、Navigation、Autonomy | Q_LATCHED；ROS 标准类型；robot_state_publisher 发布本体固定坐标边 |
| R-OUT-02 | `/rt/base/odom` | Topic | `nav_msgs/msg/Odometry` | Perception、Navigation | Q_FAST_STATE；100 Hz；最大年龄 200 ms；ROS 标准类型；frame_id=odom，child_frame_id=base_footprint；rt-control 不发 odom→base_footprint TF |
| R-OUT-03 | `/joint_states` | Topic | `sensor_msgs/msg/JointState` | Motion、Perception、Autonomy | Q_FAST_STATE；ROS 标准类型；整机各受管模块按真实采样时间发布不重叠关节子集；一关节一个权威来源；有效性与时效由模块状态配套表达 |
| R-OUT-04L | `/rt/battery/left/state` | Topic | `sensor_msgs/msg/BatteryState` | Autonomy | Q_STATE；0.2 Hz；ROS 标准类型；BMS 周期 5 s；只读，不作为业务控制入口 |
| R-OUT-04R | `/rt/battery/right/state` | Topic | `sensor_msgs/msg/BatteryState` | Autonomy | Q_STATE；0.2 Hz；ROS 标准类型；BMS 周期 5 s；只读，不作为业务控制入口 |
| R-OUT-05L | `/rt/vacuum/left/pressure` | Topic | `sensor_msgs/msg/FluidPressure` | Motion、Autonomy | Q_STATE；20～50 Hz；ROS 标准类型 |
| R-OUT-05R | `/rt/vacuum/right/pressure` | Topic | `sensor_msgs/msg/FluidPressure` | Motion、Autonomy | Q_STATE；20～50 Hz；ROS 标准类型 |
| R-OUT-19A | `/rt/ultrasonic/channel1/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19B | `/rt/ultrasonic/channel2/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19C | `/rt/ultrasonic/channel3/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19D | `/rt/ultrasonic/channel4/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19E | `/rt/ultrasonic/channel5/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19F | `/rt/ultrasonic/channel6/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19G | `/rt/ultrasonic/channel7/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-19H | `/rt/ultrasonic/channel8/range` | Topic | `sensor_msgs/msg/Range` | Autonomy | Q_FAST_STATE；最大年龄 2500 ms；ROS 标准类型 |
| R-OUT-29 | `/rt/base/wheel_observations` | Topic | `robot_rt_control_interfaces/msg/WheelObservationArray` | Navigation、Motion | Q_FAST_STATE；100 Hz；逐轮观测，供导航逐轮融合；与 R-OUT-02 同源，导航不得把两者同时作为独立观测 |
| R-OUT-30 | `/rt/base/terminal_rotation_active` | Topic | `std_msgs/msg/Bool` | Navigation、Autonomy | Q_CONTROL；50 Hz；最大年龄 300 ms；ROS 标准类型 |
| R-OUT-31 | `/rt/base/execution_state` | Topic | `std_msgs/msg/Float64MultiArray` | Navigation、Autonomy | Q_FAST_STATE；100 Hz；最大年龄 100 ms；ROS 标准类型；仅velocity模式发布；trajectory模式不创建此旧执行状态话题 |
| R-OUT-31C | `/rt_control/chassis/execution_state` | Topic | `std_msgs/msg/Float64MultiArray` | Navigation、Autonomy | Q_FAST_STATE；100 Hz；最大年龄 100 ms；ROS 标准类型；仅velocity模式发布；trajectory模式不创建此旧执行状态话题 |
| R-OUT-32 | `/rt_control/chassis/joint_states` | Topic | `sensor_msgs/msg/JointState` | Navigation、Autonomy | Q_FAST_STATE；100 Hz；最大年龄 200 ms；ROS 标准类型 |
| R-OUT-33 | `/rt/rolling/base/state` | Topic | `robot_rt_control_interfaces/msg/SwerveTrajectoryStateV2` | Navigation | Q_ROLLING_STATE；100 Hz；最大年龄 200 ms；P1：timeline_revision 是安装确认；staged_sequence 是下一交接；保留 joint_states，不发布旧91字段状态。见 contract/swerve-trajectory.md |
| R-OUT-33C | `/rt/rolling/base/configuration` | Topic | `robot_rt_control_interfaces/msg/SwerveTrajectoryConfigurationSnapshot` | Navigation、Motion | Q_LATCHED |
| R-OUT-34 | `/rt/rolling/whole_body/state` | Topic | `robot_rt_control_interfaces/msg/WholeBodyRollingState` | Motion | Q_ROLLING_STATE；100 Hz；最大年龄 200 ms；同拍发布两侧进度、共同版本、首发停车侧和全身任务终态。 |
| R-OUT-20 | `/rt/sensors/state` | Topic | `robot_rt_control_interfaces/msg/SensorStatusArray` | Motion、Autonomy | Q_STATE |
| R-OUT-21 | `/rt/infrared/state` | Topic | `robot_rt_control_interfaces/msg/DigitalInputStateArray` | Autonomy | Q_STATE |
| R-OUT-22 | `/rt/imu/data` | Topic | `sensor_msgs/msg/Imu` | Navigation | Q_FAST_STATE；ROS 标准类型 |
| R-OUT-23L | `/rt/force_torque/left_wrist/wrench` | Topic | `geometry_msgs/msg/WrenchStamped` | Motion | Q_FAST_STATE；ROS 标准类型 |
| R-OUT-23R | `/rt/force_torque/right_wrist/wrench` | Topic | `geometry_msgs/msg/WrenchStamped` | Motion | Q_FAST_STATE；ROS 标准类型 |
| R-OUT-07 | `/rt/rolling/upper/state` | Topic | `robot_rt_control_interfaces/msg/RollingJointControlState` | Motion | Q_ROLLING_STATE；50～100 Hz；最大年龄 200 ms；全身控制器按 100 Hz 发布，独立上肢控制器按 50 Hz 发布。等待实时安装裁决时不把 STAGED 映射成接受或拒绝。 |
| R-OUT-09 | `/rt/readiness` | Topic | `robot_system_interfaces/msg/DomainReadiness` | Autonomy、Motion | Q_LATCHED；1 Hz |
| R-OUT-28 | `/rt/capabilities` | Topic | `std_msgs/msg/String` | 外部/本地入口 | Q_LATCHED；ROS 标准类型 |
| R-OUT-10 | `/diagnostics` | Topic | `diagnostic_msgs/msg/DiagnosticArray` | 外部/本地入口 | Q_DIAGNOSTIC；ROS 标准类型；不得替代 Action Result 或 readiness 证据 |

## 本域消费（5 条）

| ID | ROS 名称 | 形式 | 类型 | 提供方 | 约束 |
| --- | --- | --- | --- | --- | --- |
| N-04 | `/rt/base/cmd_vel` | Topic | `geometry_msgs/msg/Twist` | Navigation | Q_CONTROL；20～50 Hz；看门狗 500 ms；ROS 标准类型；由 navigation 域发送；Twist 无 header，看门狗只使用 RT 本地接收间隔；后续 Motion 接管底盘另立协议 |
| N-07 | `/rt/base/terminal_rotation_request` | Topic | `std_msgs/msg/Bool` | Navigation | Q_CONTROL；50 Hz；看门狗 300 ms；ROS 标准类型；Navigation provides this request, as for N-04; design robot_driver#334 |
| N-08 | `/rt/rolling/base/command` | Topic | `robot_navigation_interfaces/msg/SwerveTrajectoryCommand` | Navigation | Q_CONTROL；全身控制器要求 R-IN-26 的 BASE 授权，REPLACE 和 STOP 都携带该授权的 generation。独立底盘控制器显式选择 command_mode=trajectory，使用零代次。 |
| M-09 | `/rt/rolling/upper/command` | Topic | `robot_motion_interfaces/msg/RollingJointTargetBatch` | Motion | Q_ROLLING_COMMAND；30 Hz；15 轴定长数组：right_joint1..7、left_joint1..7、updown；双臂 rad/rad/s，updown m/m/s；从 replace_from 起替换缓冲轨迹，不动的轴仍须包含 |
| M-10 | `/rt/rolling/whole_body/command` | Topic | `robot_motion_interfaces/msg/WholeBodyRollingCommand` | Motion | Q_CONTROL；30 Hz；全身组合命令。上肢点遵循 M-09 的 v3_dual_arm_updown 轴序和单位，底盘段遵循 N-08，双方共用 ROS 时间 replace_from。 |

## 已删除的 endpoint

出现在 ROS graph 中即为违约：

- `/rt/enable`
- `/rt/disable`
- `/rt/reset_fault`
- `/rt/arms/rolling/target_batch`
- `/rt/arms/rolling/state`
- `/rt/base/trajectory/command`
- `/rt/base/trajectory/state`
- `/rt/base/trajectory/configuration`
- `/rt/arms/rolling/open_session`
- `/rt/arms/rolling/close_session`
- `/cmd_vel_safe`
- `/vacuum/grip`
- `/led0/color`
- `/led1/color`
- `/led2/color`
- `/led3/color`
- `/led4/color`
- `/led5/color`
- `/head_position_controller/commands`
- `/navigation/set_base_motion_inhibit`
- `/robot_model/info`
- `/calibration/info`
- `/navigation/base_motion_gate_state`
- `/motion/base_travel_readiness`
- `/map`
- `/navigation/scan`
- `/motion/move_to_camera_view_pose`
- `/motion/plan_and_execute_pick`
- `/motion/plan_and_execute_place`
- `/vacuum/events`
- `/control/safety_state`
- `/control/set_enabled`
- `/pp/left/move`
- `/rt_control/motion/state`
- `/pp/right/move`
- `/protective_stop/reset`
- `/vacuum/state`
- `/rt_control/modules/state`
- `/vacuum/valves/set`
- `/protective_stop/state`
- `/updown/move`
- `/edge/state`
- `/cmd_vel`
- `/rt/rolling_joint_control/update`
- `/whole_body_jtc/follow_joint_trajectory`
- `/rt/joint_control/set_mode`
- `/rt/rolling_joint_control/open`
- `/rt/rolling_joint_control/close`
- `/led/set_rgbw`
- `/head/move`
- `/wheel/odom`
- `/rt/rolling_joint_control/state`
- `/rt_control/readiness`
- `/rt_control/sensors/status`
- `/infrared/state`
- `/imu/data`
- `/rt_control/left_wrist/wrench`
- `/rt_control/right_wrist/wrench`
- `/ultrasonic/channel1/range`
- `/ultrasonic/channel2/range`
- `/ultrasonic/channel3/range`
- `/ultrasonic/channel4/range`
- `/ultrasonic/channel5/range`
- `/ultrasonic/channel6/range`
- `/ultrasonic/channel7/range`
- `/ultrasonic/channel8/range`
- `/vacuum/pump/set_enabled`
- `/battery_state`
