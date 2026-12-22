"""Perception P-01/P-02 traceability field regression tests."""

from __future__ import annotations

import unittest
from pathlib import Path

import yaml


ROOT = Path(__file__).resolve().parents[2]


class PerceptionContractFieldsTest(unittest.TestCase):
    def _read(self, relative: str) -> str:
        return (ROOT / relative).read_text(encoding="utf-8")

    def test_p01_carries_task_profile_and_returns_scene(self) -> None:
        action = self._read(
            "robot_perception_interfaces/action/BuildWallTaskPlan.action"
        )
        plan = self._read("robot_perception_interfaces/msg/WallTaskPlan.msg")
        self.assertIn("unique_identifier_msgs/UUID task_id", action)
        self.assertIn("string scene_profile_id", action)
        self.assertIn("unique_identifier_msgs/UUID scene_id", plan)

    def test_sampling_closed_is_a_per_goal_feedback_extension(self) -> None:
        def fields(section):
            return [line for raw in section.splitlines()
                    if (line := raw.partition('#')[0].strip())]

        action = self._read('robot_perception_interfaces/action/UpdateWallMap.action')
        goal, result, feedback = action.split('---')
        self.assertNotIn('bool sampling_closed', fields(goal) + fields(result))
        self.assertEqual(fields(feedback), [
            'uint8 AIMING=1', 'uint8 CAPTURING=2', 'uint8 PROCESSING=3', 'uint8 COMMITTING=4',
            'robot_system_interfaces/OperationContext context', 'uint8 phase',
            'bool usable_view_obtained', 'bool capture_complete', 'uint32 valid_frames',
            'bool sampling_closed',
        ])
        service = self._read('robot_perception_interfaces/srv/FinishWallObservation.srv')
        self.assertEqual(fields(service), [
            'unique_identifier_msgs/UUID operation_id', '---', 'bool accepted',
            'uint32 valid_frames', 'robot_system_interfaces/ErrorInfo error',
        ])

    def test_sampling_closed_registry_keeps_two_distinct_milestones(self) -> None:
        entries = yaml.safe_load(self._read('contract/endpoints.yaml'))['endpoints']
        endpoints = {item['id']: item for item in entries}
        for key in ('P-IF-08', 'P-IF-14'):
            endpoint = endpoints[key]
            self.assertEqual(endpoint['producer'], 'perception')
            self.assertEqual(endpoint['consumers'], ['autonomy'])
            self.assertEqual(endpoint['qos'], 'Q_DEFAULT')
            for term in ('sampling_closed=true', 'capture_complete=true', 'operation_id'):
                self.assertIn(term, endpoint['constraint'])
        self.assertIn('external_capture_window', endpoints['P-IF-08']['constraint'])
        self.assertIn('头部停稳', endpoints['P-IF-14']['constraint'])

    def test_p02_carries_scene_arm_and_suction_constraints(self) -> None:
        action = self._read(
            "robot_perception_interfaces/action/RefineSequencePoses.action"
        )
        box = self._read("robot_perception_interfaces/msg/BoxPose.msg")
        self.assertIn("unique_identifier_msgs/UUID expected_scene_id", action)
        self.assertIn("uint8[] arms", action)
        self.assertIn("uint8[] suction_modes", action)
        self.assertIn("uint8 arm", box)
        self.assertIn("uint8 suction_mode", box)


if __name__ == "__main__":
    unittest.main()
