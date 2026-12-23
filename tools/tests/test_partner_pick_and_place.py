"""Partner mode shares the pick inputs but has its own terminal facts."""
from pathlib import Path
import unittest
import yaml

ROOT = Path(__file__).resolve().parents[2]


def sections(name):
    text = (ROOT / 'robot_motion_interfaces' / 'action' / (name + '.action')).read_text()
    return [
        [line.split('#', 1)[0].strip() for line in part.splitlines()
         if line.split('#', 1)[0].strip()]
        for part in text.split('---')
    ]


class PartnerActionTests(unittest.TestCase):
    def test_autonomy_can_reuse_pick_goal_and_confirm_base_handback(self):
        goal, result, feedback = sections('PickAndPlace')
        self.assertEqual(goal, sections('PickAndCarry')[0])
        self.assertTrue({'ArmTaskResult left', 'ArmTaskResult right',
                         'bool converged_posture_reached', 'bool base_stopped',
                         'bool base_handed_back', 'bool stop_confirmation_valid'} <= set(result))
        self.assertIn('string base_phase', feedback)

    def test_partner_uses_the_existing_wheel_observations(self):
        entries = yaml.safe_load((ROOT / 'contract/endpoints.yaml').read_text())['endpoints']
        routes = {entry['id']: entry for entry in entries}
        self.assertEqual(routes['M-IF-11']['ros_name'], '/motion/pick_and_place')
        self.assertEqual(routes['M-IF-11']['type'], 'robot_motion_interfaces/action/PickAndPlace')
        self.assertEqual(routes['M-IF-11']['producer'], 'motion')
        self.assertIn('autonomy', routes['M-IF-11']['consumers'])
        self.assertTrue({'motion', 'navigation'} <= set(routes['R-OUT-29']['consumers']))
