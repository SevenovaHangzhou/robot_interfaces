# Current task-level assignment of one physical resource in R-IN-26.
uint8 NONE=0
uint8 NAVIGATION=1
uint8 MOTION=2
uint8 UPPER=1
uint8 BASE=2
uint8 WHOLE_BODY=3

# NONE implies scope=0. A WHOLE_BODY assignment uses one generation in both slots.
uint8 owner
uint8 scope
# Compare-and-swap generation. Changes on every grant and release.
uint64 generation
# Current motion round. A terminal round does not release ownership.
uint64 epoch
unique_identifier_msgs/UUID last_change_request_id
