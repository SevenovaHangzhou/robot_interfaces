# M-IF-05 /motion/state。Motion 持续发布的执行事实，Action 结束后继续发布。
# 各项观测带自己的时间；消息重发不刷新旧观测时间。
std_msgs/Header header
unique_identifier_msgs/UUID producer_instance_id
bool active_operation_known
robot_system_interfaces/OperationContext active_context
ArmExecutionState left
ArmExecutionState right
string current_posture_id
bool updown_position_valid
float64 updown_position_m
builtin_interfaces/Time updown_observed_at
bool configuration_held
bool hold_observation_valid
builtin_interfaces/Time hold_observed_at
# Mock 执行时为 true。
bool simulated
robot_system_interfaces/ErrorInfo error
robot_system_interfaces/ErrorInfo[] warnings
# 当前阶段，与 active_context 对应。抓放阶段：planning、approach、wait_suction、
# extract、transport、carry、place、release、release_delay、return_home。
# 其他动作执行中为 moving；无活动操作时可为 idle、carry、completed、canceled、fault。
string current_stage
# 截至 header.stamp，本次动作预计剩余秒数（非负有限值）。抓取算到持箱位，
# 放箱算到返回指定姿态；不含后续动作。0 不代表成功、停稳或允许底盘转向。
float32 estimated_remaining_s
# 无法估计时为 false，忽略秒数；例如规划中或等待时间不确定。
bool remaining_time_valid
# trajectory（轨迹）、fixed_wait（配置等待）、trajectory+fixed_wait（两者）；
# 估计无效时为 unknown。
string remaining_time_source
