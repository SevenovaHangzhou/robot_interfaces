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
# 实测箱面几何中心，map 坐标系、图像曝光时间、米、单位四元数 xyzw。
# +Z 为外法向，+X 为有方向的实测箱边，+Y = +Z × +X。
# 面内轴未确定时为无效。有效性独立于 box_center_pose_valid。
geometry_msgs/PoseStamped face_center_pose
bool face_center_pose_valid
# 整箱尺寸，单位米，按 face_center_pose 的 X、Y、Z 排列，Z 为沿外法向的厚度。
# 面位姿有效且三个轴的长度均能唯一确定时有效，否则返回零向量。
geometry_msgs/Vector3 face_frame_box_dimensions_m
bool face_frame_box_dimensions_valid
# 本观测覆盖且型号相容的全部候选 ID，按 Goal 顺序。每个实测箱子仅返回一次。
string[] matched_candidate_ids
