"""Protect N-IF-16 coarse localization while adding optional upper-face estimates."""
from pathlib import Path
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[2]


class DroppedBoxTopContractTests(unittest.TestCase):
    def test_goal_preserves_reference_and_adds_optional_metric_dimensions(self):
        action = (ROOT / 'robot_navigation_interfaces/action/DetectDroppedBoxes.action').read_text()
        goal = action.split('---')[0]
        for field in ('builtin_interfaces/Time reference_stamp', 'bool reference_valid',
                      'float64 length_m', 'float64 width_m', 'float64 height_m'):
            self.assertIn(field, goal)
        self.assertIn('INVALID_GOAL', goal)
        self.assertIn('均为 0', goal)

    def test_top_validity_is_independent_of_original_coarse_position(self):
        candidate = (ROOT / 'robot_navigation_interfaces/msg/DroppedBoxCandidate.msg').read_text()
        for field in ('float64 x_m', 'float64 y_m', 'bool top_center_valid',
                      'geometry_msgs/Point top_center', 'string top_center_reason'):
            self.assertIn(field, candidate)
        self.assertIn('NaN', candidate)
        self.assertIn('AMBIGUOUS_FACE', candidate)
        registry = yaml.safe_load((ROOT / 'contract/endpoints.yaml').read_text())
        endpoint = next(e for e in registry['endpoints'] if e['id'] == 'N-IF-16')
        self.assertEqual(endpoint['producer'], 'navigation')
        self.assertEqual(endpoint['consumers'], ['autonomy'])
        self.assertIn('顶面无效不改变粗定位 ok/detected', endpoint['constraint'])
