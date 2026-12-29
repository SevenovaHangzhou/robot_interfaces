"""Keep prepare/resume separate from direct navigation and chassis velocity."""

from pathlib import Path
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[2]


def fields(relative_path):
    """Compare wire fields, including action/service section boundaries."""
    lines = (ROOT / relative_path).read_text().splitlines()
    return [value for line in lines if (value := line.partition('#')[0].strip())]


class PreparedNavigationContractTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        registry = yaml.safe_load((ROOT / 'contract/endpoints.yaml').read_text())
        cls.endpoints = {entry['id']: entry for entry in registry['endpoints']}

    def test_ownership_and_build_registration(self):
        cases = [
            ('N-18', '/navigation/prepare_and_navigate', 'navigation', 'autonomy',
             'action/PrepareAndNavigate'),
            ('N-19', '/navigation/prepare_and_navigate/resume', 'navigation', 'autonomy',
             'srv/ResumeNavigation'),
            ('R-IN-28', '/rt/base/prepare_steering', 'rt_control', 'navigation',
             'srv/PrepareSteering'),
        ]
        for key, path, provider, client, schema in cases:
            with self.subTest(key=key):
                package = f'robot_{provider}_interfaces'
                entry = self.endpoints[key]
                self.assertEqual(entry['ros_name'], path)
                self.assertEqual(entry['producer'], provider)
                self.assertEqual(entry['consumers'], [client])
                self.assertEqual(entry['qos'], 'Q_DEFAULT')
                self.assertEqual(entry['type'], f'{package}/{schema}')
                extension = schema.split('/')[0]
                self.assertEqual(entry['kind'], 'action' if extension == 'action' else 'service')
                self.assertIn(f'"{schema}.{extension}"', (ROOT / package / 'CMakeLists.txt').read_text())

    def test_token_in_feedback_only(self):
        direct = fields('robot_navigation_interfaces/action/NavigateToPoseTask.action')
        self.assertNotIn('string session_token', direct)
        self.assertEqual(fields('robot_navigation_interfaces/action/PrepareAndNavigate.action'),
                         direct + ['string session_token'])
        self.assertEqual(fields('robot_navigation_interfaces/srv/ResumeNavigation.srv'),
                         ['string session_token', '---', 'bool accepted', 'string message'])

    def test_steering_direction_and_confirmation(self):
        self.assertEqual(fields('robot_rt_control_interfaces/srv/PrepareSteering.srv'), [
            'uint8 HOLD=1', 'uint8 RELEASE=2', 'uint8 CANCEL=3', 'uint8 operation',
            'string<=64 session_token', 'uint64 sequence', 'builtin_interfaces/Time stamp',
            'float64 direction_x', 'float64 direction_y', 'float64 direction_yaw',
            '---', 'bool accepted', 'bool active', 'float64[4] target_angles_rad', 'string message',
        ])
        entry = self.endpoints['R-IN-28']
        self.assertEqual(entry['max_age_ms'], 300)
        self.assertEqual(entry['watchdog_ms'], 500)
