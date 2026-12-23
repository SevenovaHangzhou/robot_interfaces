# Local implemented proposal, not released. See contract/swerve-trajectory.md.
# One body-twist segment (MOTION) or one in-place synchronized steering segment (STEER),
# including any stopping-reserve geometry.
uint8 MOTION=0
uint8 STEER=1
uint8 kind
# s is nominal trajectory time (seconds); u=(s-segment_start_s)/duration_s.
# vx(u), vy(u), omega(u) = sum(coefficients[k]*u^k), k=0..5.
# base_footprint: +x forward, +y left, +z up; omega positive counterclockwise.
# vx/vy coefficients: m/s; omega coefficients: rad/s. All values finite.
float64 duration_s
float64[6] vx
float64[6] vy
float64[6] omega
# Segment-initial continuous, unwrapped steering branch, physical module1..4.
# rad, rad/s, rad/s^2 with derivatives in nominal s (TRACK phase rate=1).
# Never nearest-angle/per-wheel branch flips. MOTION derives steering from the center model;
# STEER uses the angle polynomials below and must match these initial branch derivatives.
float64[4] steering_angle
float64[4] steering_rate
float64[4] steering_acceleration
# STEER only: vx/vy/omega are all zero (no wheel rolls). Module i (physical module1..4)
# follows theta_i(u) = sum(steering_coefficients[6*i+k]*u^k), k=0..5, rad, on the same
# continuous branch as steering_angle. MOTION: all 24 values zero.
float64[24] steering_coefficients
# Envelope of this exact segment, from the same final admitted request.
robot_system_interfaces/SwerveSegmentBounds bounds
