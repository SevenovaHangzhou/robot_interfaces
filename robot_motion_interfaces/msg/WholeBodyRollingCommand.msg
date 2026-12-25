# M-10. Motion echoes its WHOLE_BODY grant and the R-OUT-34 motion epoch.
# Use a new sequence for STOP as well. It carries no trajectory payload.
uint8 REPLACE=1
uint8 STOP=2
uint8 operation
unique_identifier_msgs/UUID activation_session
uint64 generation
uint64 epoch
uint64 sequence
# REPLACE uses the last installed R-OUT-34 revision and a common ROS start time.
uint64 base_revision
builtin_interfaces/Time replace_from

# First REPLACE supplies both sides. An omitted side must already be final;
# keep its final flag true with an empty payload. At least one side must change.
# M-09 timing, axis order and units apply to the upper points.
bool upper_present
bool upper_final
RollingJointPoint[<=256] upper_points

# N-08 units and segment bounds. Echo the matched R-OUT-33C limits_version;
# leave both scalar fields zero if the base is omitted.
bool base_present
bool base_final
uint64 base_limits_version
float64 base_track_end_s
robot_system_interfaces/SwerveTrajectorySegment[<=16] base_segments
