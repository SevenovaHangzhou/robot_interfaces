# One Rolling point (M-09): exactly 15 axes, in fixed protocol order.
# Indices 0..6: right_joint1..7; indices 7..13: left_joint1..7 (rad, rad/s).
# Index 14: updown (m, m/s). Every point includes the lift, even when stationary.
# Time after the batch replace_from; the first point is 0.
builtin_interfaces/Duration time_from_start
float64[15] positions
float64[15] velocities
