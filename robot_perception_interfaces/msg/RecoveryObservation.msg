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
# 沿 face_center_pose 局部 X/Y/Z 的整箱完整边长，单位米。Z 是沿面法向的整箱厚度。
geometry_msgs/Vector3 face_frame_box_dimensions_m
# 面位姿有效且三个轴长均已唯一确定、有限且为正时置 true。等长 SKU 轴互换可得到同一尺寸向量。
bool face_frame_box_dimensions_valid
# 本观测覆盖且型号相容的全部候选 ID，按 Goal 顺序。每个实测箱子仅返回一次。
string[] matched_candidate_ids
