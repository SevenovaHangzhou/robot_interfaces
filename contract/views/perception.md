<!-- 本文由 tools/gen_domain_views.py 从 contract/endpoints.yaml 生成，请勿手工编辑 -->

# Perception 域接口视图

> 契约版本：2.0.0
> 事实源：`contract/endpoints.yaml`
> Wire schema：本仓库对应的 `robot_*_interfaces` IDL

本文只列 Perception 域**提供**与**消费**的跨域 endpoint，用于分域阅读。
语义约束、成功判定、重试规则和错误码以权威契约为准，本文不重复。

## 本域提供（16 条）

| ID | ROS 名称 | 形式 | 类型 | 消费方 | 约束 |
| --- | --- | --- | --- | --- | --- |
| P-01 | `/perception/build_wall_task_plan` | Action | `robot_perception_interfaces/action/BuildWallTaskPlan` | Autonomy | **Legacy V2，仅保留迁移；非 V3 工作流**；Legacy V2 固定计划协议：25箱/15序列/0.74m；不代表 V3 箱墙观测和选箱职责 |
| P-02 | `/perception/refine_sequence_poses` | Action | `robot_perception_interfaces/action/RefineSequencePoses` | Autonomy | **Legacy V2，仅保留迁移；非 V3 工作流**；Legacy V2 序列精定位协议；不代表 V3 墙图更新和掉箱识别 |
| P-03 | `/perception/obstacle_cloud` | Topic | `robot_perception_interfaces/msg/ObstacleCloud` | Motion | Q_STATE；**产品预留，Demo 不部署** |
| P-04 | `/perception/readiness` | Topic | `robot_system_interfaces/msg/DomainReadiness` | Autonomy | Q_LATCHED；1 Hz |
| P-IF-01 | `/perception/set_sku_catalog` | Service | `robot_perception_interfaces/srv/SetSkuCatalog` | Autonomy | — |
| P-IF-03 | `/perception/get_wall_map` | Service | `robot_perception_interfaces/srv/GetWallMap` | Autonomy | — |
| P-IF-04 | `/perception/wall_map` | Topic | `robot_perception_interfaces/msg/WallMap` | Autonomy、外部/本地入口 | Q_LATCHED |
| P-IF-05 | `/perception/wall_map_status` | Topic | `robot_perception_interfaces/msg/WallMapStatus` | Autonomy、外部/本地入口 | Q_STATE |
| P-IF-06 | `/perception/recognize_dropped_boxes` | Action | `robot_perception_interfaces/action/RecognizeDroppedBoxes` | Autonomy | — |
| P-IF-14 | `/perception/finish_wall_observation` | Service | `robot_perception_interfaces/srv/FinishWallObservation` | Autonomy | — |
| P-IF-08 | `/perception/update_wall_map` | Action | `robot_perception_interfaces/action/UpdateWallMap` | Autonomy | — |
| P-IF-09 | `/perception/camera/head/color/image_rect/compressed` | Topic | `sensor_msgs/msg/CompressedImage` | Autonomy、外部/本地入口 | Q_SENSOR；ROS 标准类型 |
| P-IF-10 | `/perception/camera/chest/color/image_rect/compressed` | Topic | `sensor_msgs/msg/CompressedImage` | Autonomy、外部/本地入口 | Q_SENSOR；ROS 标准类型 |
| P-IF-11 | `/perception/boxes/head/image_annotated/compressed` | Topic | `sensor_msgs/msg/CompressedImage` | Autonomy、外部/本地入口 | Q_SENSOR；ROS 标准类型 |
| P-IF-12 | `/perception/camera/head/camera_info` | Topic | `sensor_msgs/msg/CameraInfo` | Autonomy、外部/本地入口 | Q_SENSOR；ROS 标准类型 |
| P-IF-13 | `/perception/camera/chest/camera_info` | Topic | `sensor_msgs/msg/CameraInfo` | Autonomy、外部/本地入口 | Q_SENSOR；ROS 标准类型 |

## 本域消费（14 条）

| ID | ROS 名称 | 形式 | 类型 | 提供方 | 约束 |
| --- | --- | --- | --- | --- | --- |
| P-NAV-01 | `/odom` | Topic | `nav_msgs/msg/Odometry` | Navigation | Q_FAST_STATE；50 Hz；最大年龄 200 ms；ROS 标准类型 |
| P-NAV-02 | `/tf` | Topic | `tf2_msgs/msg/TFMessage` | Navigation | ROS 标准类型；map → odom 由 Navigation 发布；Perception 通过 TF 查询 map→odom |
| N-10 | `/navigation/semanticmap/landmark_array` | Topic | `robot_navigation_interfaces/msg/LandmarkArray` | Navigation | Q_STATE |
| N-11 | `/navigation/semanticmap/add_landmark` | Service | `robot_navigation_interfaces/srv/AddLandmark` | Navigation | — |
| N-12 | `/navigation/semanticmap/add_current_landmark` | Service | `robot_navigation_interfaces/srv/AddCurrentLandmark` | Navigation | — |
| N-13 | `/navigation/semanticmap/update_landmark` | Service | `robot_navigation_interfaces/srv/UpdateLandmark` | Navigation | — |
| N-14 | `/navigation/semanticmap/remove_landmark` | Service | `robot_navigation_interfaces/srv/RemoveLandmark` | Navigation | — |
| N-15 | `/navigation/semanticmap/get_landmark` | Service | `robot_navigation_interfaces/srv/GetLandmark` | Navigation | — |
| N-16 | `/navigation/semanticmap/get_map` | Service | `robot_navigation_interfaces/srv/GetSemanticMap` | Navigation | — |
| R-IN-16 | `/rt/head/move` | Action | `robot_rt_control_interfaces/action/MoveHead` | RT-Control | — |
| R-OUT-01 | `/tf` | Topic | `tf2_msgs/msg/TFMessage` | RT-Control | ROS 标准类型；robot_state_publisher 发布本体动态 TF |
| R-OUT-01S | `/tf_static` | Topic | `tf2_msgs/msg/TFMessage` | RT-Control | Q_LATCHED；ROS 标准类型；robot_state_publisher 发布本体固定坐标边 |
| R-OUT-02 | `/rt/base/odom` | Topic | `nav_msgs/msg/Odometry` | RT-Control | Q_FAST_STATE；100 Hz；最大年龄 200 ms；ROS 标准类型；frame_id=odom，child_frame_id=base_footprint；rt-control 不发 odom→base_footprint TF |
| R-OUT-03 | `/joint_states` | Topic | `sensor_msgs/msg/JointState` | RT-Control | Q_FAST_STATE；ROS 标准类型；整机各受管模块按真实采样时间发布不重叠关节子集；一关节一个权威来源；有效性与时效由模块状态配套表达 |

## 本域禁止的通信边

- 不得访问 `/navigation/navigate_to_pose`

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
