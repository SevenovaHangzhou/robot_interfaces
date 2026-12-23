# Advantech field interface release candidate

[接口 #36](https://github.com/SevenovaHangzhou/robot_interfaces/pull/36) 是现场整合候选。本文件记录来源和兼容边界，不代表已经部署或通过整机实机验收。

## 现场来源

| 域 | 现场来源 | 整合时的权威内容 |
| --- | --- | --- |
| Motion | `interfaces-motion-rolling15-a349e50fd976/src` | `robot_motion_interfaces`、现场 Rolling 15 轴、换电和运控接口 |
| Navigation | `robot_interfaces@6cef8778fee3e8bff2bc6a4b14c832f909ac4c47` | Navigation 包、Swerve 轨迹包和导航端点 |
| Perception | NX `joint_8311_20261222_update_chest2_4_2_head8` | `robot_perception_interfaces` 及其现场契约注册、变更日志和门禁测试 |
| RT-Control | `robot_interfaces@c21d407544d04907224fdad19b2c7b980a12b2f3` | `robot_rt_control_interfaces`、15 轴和 `STOP_POSITION_GUARD` |
| Autonomy | 研华 `interfaces-f7eb9d9` 加 Motion/Perception 安装覆盖 | 作为消费者证据，不覆盖公共接口包权威内容 |

## 统一 wire schema

整合候选采用双臂加升降的 15 轴 Rolling 数组。

```text
right_joint1..7, left_joint1..7, updown
```

`M-09`、`R-IN-02`、`R-IN-22` 和 `R-OUT-07` 统一使用 `v3_dual_arm_updown`。`R-OUT-07` 保留 `STOP_POSITION_GUARD=7`。

当前 Autonomy 源码没有导入 `RollingJointPoint`、`RollingJointTargetBatch`，也没有向 `/rt/arms/rolling/target_batch` 创建 publisher。Autonomy 只调用 `PickAndCarry`、`MoveToPosture`、`PlaceCarriedBoxes`、`TerminateTask` 和 `ResetTask` 等高层接口。Autonomy 运行环境仍需从 `interfaces-f7eb9d9` 重建到本候选 SHA，确保依赖包的类型支持一致。这个步骤不需要修改 Autonomy 业务代码。

## 主线对齐与切换顺序

- 保留主线 #38 的 M-IF-05 动作阶段与剩余时间估计，包括嵌套 `ManipulationState` 的换电结果与反馈。进度不是停稳或运动许可。
- 保留主线 #37 的 P-IF-08、P-IF-14：`sampling_closed` 只表示停止接收新帧，不等于头部已停稳或资源已释放，成功应答仍按 `capture_complete` 约束。两个接口均由视觉提供，调度消费。
- R-IN-18/19/20 从公共契约移除，服务名不变；[驱动 #451](https://github.com/SevenovaHangzhou/robot_driver/pull/451) 提供 `rt_control_interfaces/srv/RtEnable`，与[操作台 #40](https://github.com/SevenovaHangzhou/robot_operator_web/pull/40) 和外部脚本同窗切换。旧客户端不兼容。
- 各域确认后先锁定公共接口合并 SHA，再更新驱动和操作台配套锁，五域重建并做隔离联调。上线前记录各域实际运行的版本、配置和覆盖层；任一环节失败，按同一份部署清单整体回退，不单独回退接口或某一端。现场来源各不相同，不能用单个旧 SHA 替代整套回退清单。

## 初始整合验证（主线对齐前）

当时执行并通过以下检查。

- `python3 tools/gen_domain_views.py --check --master-table contract/interface-table.md`
- `python3 tools/contract_gate.py`
- `python3 tools/error_code_gate.py`
- `python3 tools/changelog_gate.py --base main`
- `python3 -m unittest discover -s tools/tests -p 'test_*.py'`，73 项通过
- `git diff --check`
- `source /opt/ros/humble/setup.bash && colcon build --event-handlers console_direct+`，8 个包构建通过
- `colcon test --event-handlers console_direct+`，17 个测试通过，0 errors、0 failures、0 skipped

本候选分支未进行现场部署、跨域 ROS smoke test 或整机实机验收。部署前需要先更新 Autonomy 的公共接口环境，再统一升级五域并验证回滚 SHA。
