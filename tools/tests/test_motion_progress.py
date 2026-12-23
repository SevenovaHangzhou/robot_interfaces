"""Keep the Motion progress extension compatible with deployed consumers."""
from pathlib import Path
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[2]


class MotionProgressTests(unittest.TestCase):
    def test_progress_fields_follow_the_existing_state_in_wire_order(self):
        text = (ROOT / 'robot_motion_interfaces/msg/ManipulationState.msg').read_text()
        fields = [line.split('#', 1)[0].strip() for line in text.splitlines()]
        fields = [field for field in fields if field]
        start = fields.index('robot_system_interfaces/ErrorInfo[] warnings') + 1
        self.assertEqual(fields[start:start + 4], [
            'string current_stage',
            'float32 estimated_remaining_s',
            'bool remaining_time_valid',
            'string remaining_time_source',
        ])

    def test_autonomy_can_distinguish_unknown_time_from_zero(self):
        entries = yaml.safe_load((ROOT / 'contract/endpoints.yaml').read_text())['endpoints']
        state = next(entry for entry in entries if entry['id'] == 'M-IF-05')
        self.assertEqual(state['type'], 'robot_motion_interfaces/msg/ManipulationState')
        self.assertEqual(state['producer'], 'motion')
        self.assertIn('autonomy', state['consumers'])
        for term in ('current_stage', 'estimated_remaining_s', 'remaining_time_valid',
                     'remaining_time_source', 'unknown', 'trajectory+fixed_wait'):
            self.assertIn(term, state['constraint'])
