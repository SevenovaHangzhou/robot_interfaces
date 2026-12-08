# 掉箱搜索里新看到的一个箱子。不写入正常箱子库，不恢复原箱 ID。
string observation_id
bool matched_candidate_known
string matched_candidate_id
bool sku_known
string sku_id
# map 下的箱体中心和朝向。
geometry_msgs/PoseStamped box_center_pose
bool box_center_pose_valid
geometry_msgs/Vector3 dimensions_m
builtin_interfaces/Time observed_at
bool confidence_known
float32 confidence
# 本次选中的箱面；可与箱体中心分别有效。frame_id=map，stamp=图像曝光时间，使用曝光时刻 TF。
# 原点为箱面几何中心；+Z 为纸板外法向，+X 沿已约定的有向箱边，+Y=+Z×+X。
geometry_msgs/PoseStamped face_center_pose
# 面中心和完整朝向均确定时为 true；绕法向存在未约定的对称歧义时为 false。
bool face_center_pose_valid
