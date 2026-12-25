# R-OUT-34. Phases use the codes below (not the independent R-OUT-33 codes).
uint8 HOLDING=0
uint8 TRACK=1
uint8 STOPPING=2
uint8 FAULT=3
uint8 OUTCOME_NONE=0
uint8 OUTCOME_RUNNING=1
uint8 OUTCOME_COMPLETED=2
uint8 OUTCOME_CANCELED=3
uint8 OUTCOME_PROTECTED=4
uint8 OUTCOME_FAULT=5
uint8 SIDE_NONE=0
uint8 SIDE_UPPER=1
uint8 SIDE_BASE=2
uint8 SIDE_BOTH=3

# Receipt codes are shared with SwerveTrajectoryStateV2. A staged edit has not yet installed.
uint8 RESULT_NONE=0
uint8 RESULT_STAGED=2
uint8 RESULT_STOP_ACCEPTED=4
uint8 RESULT_REJECTED=5
uint8 RESULT_CANCELED=6
uint8 RESULT_INSTALLED=7

# ROS time of the observation. Phase values below are in seconds.
builtin_interfaces/Time snapshot_time
uint64 state_sequence
unique_identifier_msgs/UUID activation_session
# Zero when there is no WHOLE_BODY grant. Epoch is the motion round, not R-OUT-07.epoch.
uint64 generation
uint64 epoch
bool command_ready
# Match the latched R-OUT-33C configuration before preparing any REPLACE.
uint64 configuration_id
uint64 limits_version
# The revision and high-water mark refer to the current epoch, even while braking.
uint64 timeline_revision
uint64 last_consumed_sequence
# Identity of the M-10 request that produced the latest decision, including rejects.
unique_identifier_msgs/UUID last_command_session
uint64 last_command_generation
uint64 last_command_epoch
uint64 last_sequence
uint8 last_result
uint16 reason
uint8 outcome
uint8 first_stop_side

# Last ended M-10 round in this activation. The terminal revision identifies the
# last installed edit before the timeline was invalidated. Zero means none.
# This record survives new edits and independent motion. Check measured rest separately.
uint64 terminal_generation
uint64 terminal_epoch
uint64 terminal_revision
uint8 terminal_outcome
uint8 terminal_first_stop_side

uint8 upper_phase
uint64 upper_active_sequence
uint64 upper_staged_sequence
float64 upper_phase_s
bool upper_final
bool upper_completed
bool upper_measured_stopped

uint8 base_phase
uint64 base_active_sequence
uint64 base_staged_sequence
float64 base_phase_s
bool base_final
bool base_completed
bool base_measured_stopped
