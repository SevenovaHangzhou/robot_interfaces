cmake_minimum_required(VERSION 3.8)
project(robot_system_interfaces)

find_package(ament_cmake REQUIRED)
find_package(rosidl_default_generators REQUIRED)
find_package(std_msgs REQUIRED)
find_package(unique_identifier_msgs REQUIRED)

rosidl_generate_interfaces(${PROJECT_NAME}
  "msg/ErrorCode.msg"
  "msg/ErrorInfo.msg"
  "msg/DomainReadiness.msg"
  "msg/OperationContext.msg"
  "msg/SwerveTrajectorySegment.msg"
  "msg/SwerveSegmentBounds.msg"
  DEPENDENCIES std_msgs unique_identifier_msgs
)

ament_package()
