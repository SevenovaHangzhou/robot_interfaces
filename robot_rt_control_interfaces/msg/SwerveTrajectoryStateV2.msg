# R-OUT-33 /rt/rolling/base/state. RT-Control -> Navigation.
# Rolling installation and execution state. See contract/swerve-trajectory.md.
uint8 TRACK=1
uint8 STOPPING=2
uint8 HOLDING=3
uint8 FAULT=4
uint8 RESULT_NONE=0
uint8 RESULT_STAGED=2
uint8 RESULT_STOP_ACCEPTED=4
uint8 RESULT_REJECTED=5
uint8 RESULT_CANCELED=6
uint8 RESULT_INSTALLED=7
uint8 REASON_NONE=0
uint8 REASON_SESSION=1
uint8 REASON_EPOCH=2
uint8 REASON_SEQUENCE=3
uint8 REASON_NOT_READY=4
uint8 REASON_BUSY=5
uint8 REASON_CONFIGURATION=6
uint8 REASON_CLOCK_UNCONFIRMED=7
uint8 REASON_CLOCK_JUMP=8
uint8 REASON_LATE=9
uint8 REASON_EXPIRED=10
uint8 REASON_BASE_CHANGED=11
uint8 REASON_GEOMETRY=12
uint8 REASON_CONTINUITY=13
uint8 REASON_LIMIT=14
uint8 REASON_STOP_RESERVE=15
uint8 REASON_STOP_REQUESTED=16
uint8 REASON_TRACK_END=17
uint8 REASON_DISABLED=18
uint8 REASON_FAULT=19
uint8 REASON_OPERATION=20
uint8 REASON_NOT_STOPPED=21
uint8 REASON_LIMITS_VERSION=22
uint8 REASON_ENVELOPE_MISMATCH=23
uint8 REASON_LATE_LEAD=24
uint8 REASON_LATE_HANDOFF=25
uint8 REASON_CAPACITY=26
uint8 REASON_HORIZON=27
uint8 QUANTITY_NONE=0
uint8 QUANTITY_STEERING_ANGLE=1
uint8 QUANTITY_STEERING_RATE=2
uint8 QUANTITY_STEERING_ACCELERATION=3
uint8 QUANTITY_STEERING_JERK=4
uint8 QUANTITY_WHEEL_SPEED=5
uint8 QUANTITY_WHEEL_ACCELERATION=6
uint8 QUANTITY_LINEAR_SPEED=7
uint8 QUANTITY_LINEAR_ACCELERATION=8
uint8 QUANTITY_ANGULAR_SPEED=9
uint8 QUANTITY_ANGULAR_ACCELERATION=10
uint8 QUANTITY_EQUIVALENT_JERK=11
uint8 QUANTITY_CENTRIPETAL=12
uint8 QUANTITY_STOP_RESERVE=13
uint8 QUANTITY_CONTINUITY=14
uint8 REJECT_SEGMENT_NONE=255
# Monotonic state_sequence within activation_session; snapshot_time is ROS time
# of this actual coherent snapshot, not a refreshed old observation timestamp.
builtin_interfaces/Time snapshot_time
uint64 state_sequence
unique_identifier_msgs/UUID activation_session
# The unified writer requires a task assignment. Zero generation means no BASE grant.
bool authority_required
uint64 generation
uint64 epoch
bool command_ready
# True while WHOLE_BODY is granted or a combined edit, execution or linked stop
# still occupies the base. Navigation must not claim these revisions or send STOP.
# False alone grants no authority. The standalone base writer always reports false.
bool whole_body_active
bool clock_synchronized
# Immutable model/ordinary limits for this activation, not a revision protocol.
bool configuration_valid
uint64 configuration_id
# Hash of effective geometry and Limits; REPLACE echoes this exact value.
uint64 limits_version
uint8 phase
# Zero means absent. Active epoch may precede current epoch during STOPPING.
uint64 active_epoch
uint64 active_sequence
# Latest successfully installed REPLACE sequence in this epoch. Activation does
# not change this value. STOP/FAULT invalidate the timeline and reset it to zero.
uint64 timeline_revision
# Earliest installed future start, zero when none. This is not a send barrier.
uint64 staged_sequence
# High-water mark of consumed command sequences in the CURRENT epoch.
uint64 last_consumed_sequence
# Latest command decision, identified even when its session/epoch was rejected.
# STAGED is not installation. Recover missed INSTALL results from timeline_revision.
# Activation is reported separately via active_sequence and active_replace_from.
unique_identifier_msgs/UUID last_command_session
uint64 last_command_generation
uint64 last_command_epoch
uint64 last_sequence
uint8 last_result
uint8 reason
# Segment index 0..15; REJECT_SEGMENT_NONE for failures not tied to a segment.
# QUANTITY_NONE: value/limit are zero. Otherwise SI units of the named quantity.
# Continuity reports the differing physical quantity and absolute deviation/tolerance.
uint8 reject_segment
uint8 reject_quantity
float64 reject_value
float64 reject_limit
# Persistent current/most recent stop cause, independent of command rejection.
uint8 stop_reason
builtin_interfaces/Time active_replace_from
# Earliest installed future handoff, zero when none.
builtin_interfaces/Time staged_replace_from
# Phase relative to active_replace_from: seconds, ds/dt, d^2s/dt^2 [1/s], d^3s/dt^3 [1/s^2].
# TRACK is rate=1, acceleration=jerk=0. STOPPING shares ONE phase for all wheels.
float64 phase_s
float64 phase_rate
float64 phase_acceleration
float64 phase_jerk
# Remaining nominal TRACK geometry [s], zero without active TRACK.
float64 track_remaining_s
# Recovery reference at snapshot time, NOT measured feedback or stop evidence.
# Finite values when valid; consumers must ignore all arrays when false.
bool reference_valid
# base_footprint x/y/yaw: m/s,m/s,rad/s; m/s^2,m/s^2,rad/s^2;
# m/s^3,m/s^3,rad/s^3. Physical time derivatives include common-phase scaling.
float64[3] body_twist
float64[3] body_acceleration
float64[3] body_jerk
# Fixed physical module1..4, continuous unwrapped heading, rad/rad/s/rad/s^2.
float64[4] steering_angle
float64[4] steering_rate
float64[4] steering_acceleration
# Signed wheel-ground linear speed [m/s], not drive-shaft rad/s.
float64[4] wheel_speed
# True only from fresh measured wheel speed and valid measured steering rate
# (hardware or >=2 distinct fresh angle observations), under configured criteria.
# False includes unknown. HOLDING/zero reference alone never proves physical stop.
bool measured_stopped
