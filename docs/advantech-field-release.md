# Advantech field interface release candidate

状态为现场整合候选，当前分支为 `advantech-field`。本文件记录来源和兼容边界，不代表已经部署或通过整机实机验收。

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

## 验证

已执行并通过以下检查。

- `python3 tools/gen_domain_views.py --check --master-table contract/interface-table.md`
- `python3 tools/contract_gate.py`
- `python3 tools/error_code_gate.py`
- `python3 tools/changelog_gate.py --base main`
- `python3 -m unittest discover -s tools/tests -p 'test_*.py'`，73 项通过
- `git diff --check`
- `source /opt/ros/humble/setup.bash && colcon build --event-handlers console_direct+`，8 个包构建通过
- `colcon test --event-handlers console_direct+`，17 个测试通过，0 errors、0 failures、0 skipped

本候选分支未进行现场部署、跨域 ROS smoke test 或整机实机验收。部署前需要先更新 Autonomy 的公共接口环境，再统一升级五域并验证回滚 SHA。
