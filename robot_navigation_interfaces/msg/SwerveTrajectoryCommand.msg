# N-08 /rt/base/trajectory/command. Navigation -> RT-Control.
# Local implemented proposal, not released. See contract/swerve-trajectory.md.
uint8 REPLACE=1
uint8 STOP=2
uint8 MAX_SEGMENTS=16
uint8 operation
# RT-issued nonzero UUID, fresh on every activation including process restarts.
unique_identifier_msgs/UUID activation_session
# RT-issued nonzero admission generation. STOP/invalidation fences the old epoch.
uint64 epoch
# Nonzero, strictly increasing within (activation_session, epoch), no wrap.
# Consumed before validation; duplicates never extend authorization or restart work.
uint64 sequence
# REPLACE only: currently executing sequence, or 0 when holding without a path.
# Must still match at handoff. Never refers to a staged/inflight command.
uint64 base_active_sequence
# REPLACE only: original shared-ROS-time start and exclusive TRACK authorization
# end. Arrival/validation/retransmission MUST NOT move either timestamp.
builtin_interfaces/Time replace_from
builtin_interfaces/Time valid_until
# Normal tracking ends at this nominal s; 0 < track_end_s < sum(duration_s).
# Remaining geometry is stopping reserve, never ordinary TRACK authorization.
float64 track_end_s
# REPLACE: 1..16 segments, complete immutable geometry including stop reserve.
# STOP: empty; all REPLACE-only scalars/times zero. STOP does not wait for geometry,
# clock synchronization or the non-RT validation worker.
robot_system_interfaces/SwerveTrajectorySegment[<=16] segments
