# 掉箱粗定位的一个候选。坐标系和观测时间由 DetectDroppedBoxes 的 Result 统一给出。
float64 x_m
float64 y_m
# x_m/y_m 仍表示观测体素包围盒的水平中心。
# 只有 top_center_valid=true 才能使用 top_center。
# top_center 为当前朝上表面的中心，单位 m，使用 Result 的 odom 坐标系与时间。
# 不是固定箱体 +Z 面，也不是包围盒顶部中心。不承诺抓取可行性。
bool top_center_valid
geometry_msgs/Point top_center
# VALID / NOT_REQUESTED / INSUFFICIENT_POINTS / NO_UPWARD_FACE /
# INCOMPLETE_OR_SIZE_MISMATCH / AMBIGUOUS_FACE。无效时三个分量均为 NaN。
# 顶面无效不改变粗定位的 ok/detected，不能据此判定现场无箱。
string top_center_reason
