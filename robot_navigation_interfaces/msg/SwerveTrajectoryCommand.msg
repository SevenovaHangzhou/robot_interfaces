# N-08 /rt/rolling/base/command. Navigation -> RT-Control.
# Rolling suffix replacement. See contract/swerve-trajectory.md.
uint8 REPLACE=1
uint8 STOP=2
uint8 MAX_SEGMENTS=16
uint32 MAX_HANDOFF_NS=750000000
uint8 operation
# RT-issued nonzero UUID, fresh on every activation including process restarts.
unique_identifier_msgs/UUID activation_session
# R-IN-26 BASE grant, echoed on STOP and REPLACE. Zero for standalone operation.
uint64 generation
# RT-issued motion epoch. STOP/invalidation fences the old epoch.
uint64 epoch
# Nonzero, strictly increasing within (activation_session, epoch), no wrap.
# Consumed before validation; duplicates never extend authorization or restart work.
uint64 sequence
# REPLACE: latest RT-installed timeline revision, zero in a new epoch.
uint64 base_revision
# REPLACE only: shared ROS start; arrival/validation/retransmission cannot move it.
builtin_interfaces/Time replace_from
# Echo the RT-Control state/configuration value without recomputing it.
uint64 limits_version
# Normal tracking ends at this nominal s; 0 < track_end_s < sum(duration_s).
# Remaining geometry is stopping reserve, never ordinary TRACK authorization.
float64 track_end_s
# REPLACE: 1..16 segments, complete immutable geometry including stop reserve.
# STOP: empty; all REPLACE-only scalars/times zero. The serialized non-RT callback
# sets an atomic STOP request; no geometry or clock validation is required for STOP.
robot_system_interfaces/SwerveTrajectorySegment[<=16] segments
