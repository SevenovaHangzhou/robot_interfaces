# One point of a rolling batch. Axis order and units: contract axis_sets.v3_dual_arm_updown
# (right_joint1..7, then left_joint1..7, then updown; arm positions rad and velocities rad/s,
# updown position m and velocity m/s). Every axis is present, including stationary axes.

# Time after the batch's replace_from; the first point is 0.
builtin_interfaces/Duration time_from_start
float64[15] positions
float64[15] velocities
