"""V3 axis order is a semantic contract: Rolling uses fixed 15-axis arrays in this order."""

import copy
from pathlib import Path
import unittest

import yaml

from tools import contract_gate

ROOT = Path(__file__).resolve().parents[2]
NAMES = [f"{side}_joint{i}" for side in ("right", "left") for i in range(1, 8)]


class V3RollingAxesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.contract = yaml.safe_load((ROOT / "contract/endpoints.yaml").read_text())

    def test_registered_order_and_units(self):
        axes = self.contract["axis_sets"]["v3_dual_arm"]
        self.assertEqual(axes["joint_names"], NAMES)
        self.assertEqual(axes["count"], 14)
        self.assertEqual((axes["position_unit"], axes["velocity_unit"]), ("rad", "rad/s"))

    def test_trajectory_endpoints_reference_the_same_axis_set(self):
        endpoints = {entry["id"]: entry for entry in self.contract["endpoints"]}
        # Rolling 为定长 15 轴数组；FJT 与流式轨迹按名称匹配同一 15 轴集合
        for identifier in ("M-09", "R-OUT-07", "R-IN-02", "R-IN-22"):
            self.assertEqual(endpoints[identifier]["axis_set"], "v3_dual_arm_updown")
        axes = self.contract["axis_sets"]["v3_dual_arm_updown"]
        self.assertEqual(axes["joint_names"], NAMES + ["updown"])
        self.assertEqual(axes["count"], 15)

    def test_rolling_wire_arrays_match_the_axis_set(self):
        point = (ROOT / "robot_motion_interfaces/msg/RollingJointPoint.msg").read_text()
        self.assertIn("float64[15] positions", point)
        self.assertIn("float64[15] velocities", point)
        state = (ROOT / "robot_rt_control_interfaces/msg/RollingJointControlState.msg").read_text()
        self.assertIn("uint8 STOP_POSITION_GUARD=7", state)
        self.assertIn("uint8 NOT_STOPPABLE=7", state)

    def test_gate_rejects_unknown_axis_reference(self):
        document = copy.deepcopy(self.contract)
        endpoint = next(entry for entry in document["endpoints"] if entry["id"] == "M-09")
        endpoint["axis_set"] = "missing"
        self.assertTrue(any("unknown axis_set" in finding
                            for finding in contract_gate.validate(document)))

    def test_gate_rejects_duplicate_axis_names(self):
        document = copy.deepcopy(self.contract)
        document["axis_sets"]["v3_dual_arm"]["joint_names"][-1] = "right_joint1"
        self.assertTrue(any("duplicate names" in finding
                            for finding in contract_gate.validate(document)))

    def test_old_business_interfaces_are_explicitly_legacy(self):
        entries = {entry["id"]: entry for entry in self.contract["endpoints"]}
        for identifier in ("G-01", "P-01", "P-02", "M-08", "N-17"):
            self.assertTrue(entries[identifier]["legacy_only"])
            self.assertIn("V2", entries[identifier]["note"])
        task = (ROOT / "robot_autonomy_interfaces/action/ExecuteDemoTask.action").read_text()
        self.assertIn("V3", task)
        self.assertNotIn("# 但不直接控制 RT-Control。", task)


if __name__ == "__main__":
    unittest.main()
