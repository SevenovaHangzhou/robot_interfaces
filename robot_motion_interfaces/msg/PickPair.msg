# 一次整组抓取的目标：最多左右各一个箱子。
uint8 PURPOSE_UNSPECIFIED=0
uint8 NORMAL_PICK=1
uint8 DROPPED_BOX_RECOVERY=2

robot_system_interfaces/OperationContext context
uint8 purpose
# 目标所在 map 坐标的身份。uses_wall_map=true 时填视觉快照的
# WallMapReference.navigation_map_version（视觉部署配置的物理地图身份，默认 physical_map_v1），
# 三项快照引用须与同一份快照完全一致。它不是导航语义地图的版本号。
string navigation_map_version
# 是否按本组引用使用箱墙快照。单箱掉落回收可随 Goal 带图避障；目标箱根据吸附面 TCP 和边长建模。
bool uses_wall_map
unique_identifier_msgs/UUID wall_producer_instance_id
uint64 wall_map_version
# 目标是否来自缓存的旧观测。只描述来源。
bool uses_cached_observation
# 换算 TCP 时 map 下的 base_link 位姿。Motion 用它把随 Goal 下发的箱墙从 map 换算到规划场景。
# Autonomy 负责：停稳后换算、换算后立即下发、抓取期间底盘不动。
geometry_msgs/PoseStamped base_pose_at_target_generation
# 引用 Motion 管理的版本化配置，不携带环境几何或关节角。
string collision_scene_profile_id
string carry_posture_id
PickTarget left
PickTarget right
