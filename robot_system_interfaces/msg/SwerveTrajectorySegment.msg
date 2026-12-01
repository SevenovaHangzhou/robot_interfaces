# Local implemented proposal, not released. See contract/swerve-trajectory.md.
# One quintic body-twist segment, including any stopping-reserve geometry.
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
# Never nearest-angle/per-wheel branch flips. These are branch/continuity data,
# not independent steering polynomials; wheel commands use the same center model.
float64[4] steering_angle
float64[4] steering_rate
float64[4] steering_acceleration
