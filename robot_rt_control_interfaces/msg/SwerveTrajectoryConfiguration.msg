# Immutable effective configuration for one activation_session. No revision
# transactions: changing any value requires deactivate/configure/new activation.
# Included in SwerveTrajectoryState; meaningful only when configuration_valid.
# All values finite; physical modules1..4 in that exact order, never FL/FR aliases.
# Center-module model in base_footprint, metres; wheel-ground radius must be >0.
# Steering theta uses existing calibrated external-encoder body coordinates,
# not raw URDF joint directions. Navigation must retain physical module identity.
float64[4] module_x
float64[4] module_y
float64[4] wheel_radius
# Continuous unwrapped steering travel limits [rad], min < max.
float64[4] steering_min
float64[4] steering_max
# Positive ordinary-motion bounds, not enhanced terminal-rotation limits.
float64[4] max_steering_rate
float64[4] max_steering_acceleration
float64[4] max_steering_jerk
# Ground linear speed/acceleration [m/s, m/s^2], signed speed magnitude bound.
float64[4] max_wheel_speed
float64[4] max_wheel_acceleration
# m/s, rad/s, m/s^2, rad/s^2, equivalent m/s^3, respectively.
# Equivalent jerk norm uses farthest module-center radius, not wheel radius.
float64 max_linear_speed
float64 max_angular_speed
float64 max_linear_acceleration
float64 max_angular_acceleration
float64 max_equivalent_jerk
# STOP braking bounds [m/s^2, equivalent m/s^3], also used to certify the stopping reserve.
# Ordinary TRACK, including a lower-speed replacement, uses max_linear_acceleration and
# max_equivalent_jerk. Hardware faults may require protection instead of controlled braking.
float64 max_linear_deceleration
float64 max_braking_jerk
# Bound on |omega| * |(vx, vy)| [m/s^2]: centripetal part of the ground acceleration.
float64 max_centripetal_acceleration
# Per-module steering acceleration/jerk of every stop [rad/s^2, rad/s^3]; headroom above
# max_steering_acceleration/jerk used by ordinary motion.
float64[4] max_steering_braking_acceleration
float64[4] max_steering_braking_jerk
# Seconds: minimum future handoff lead; jump tolerance >0. Explicit config,
# never inferred from DDS latency. Synchronization validity is a separate state.
float64 minimum_lead_s
# Maximum supported RT update interval [s], finite >0; only cycle-validity checking.
# P0 stopping/handoff margin is independent (trajectory_handoff_margin_s).
float64 max_update_period_s
# Reserved in P0: zero; not a required parameter or an admission condition.
float64 clock_error_bound_s
float64 clock_jump_tolerance_s
# Actual observation/stop criteria: >0 seconds, m/s and rad/s thresholds.
float64 feedback_max_age_s
float64 stopped_wheel_speed
float64 stopped_steering_rate
