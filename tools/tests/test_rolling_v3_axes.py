"""V3 axis order is a semantic contract for the field 15-axis Rolling wire schema."""

import copy
from pathlib import Path
import unittest

import yaml

from tools import contract_gate

ROOT = Path(__file__).resolve().parents[2]
NAMES = [f"{side}_joint{i}" for side in ("right", "left") for i in range(1, 8)] + ["updown"]


class V3RollingAxesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.contract = yaml.safe_load((ROOT / "contract/endpoints.yaml").read_text())

    def test_registered_order_and_units(self):
        arms = self.contract["axis_sets"]["v3_dual_arm"]
        self.assertEqual(arms["joint_names"], NAMES[:-1])
        self.assertEqual(arms["count"], 14)
        self.assertEqual((arms["position_unit"], arms["velocity_unit"]), ("rad", "rad/s"))
        axes = self.contract["axis_sets"]["v3_dual_arm_updown"]
        self.assertEqual(axes["joint_names"], NAMES)
        self.assertEqual(axes["count"], 15)
        self.assertEqual((axes["position_unit"], axes["velocity_unit"]), ("rad；updown 为 m", "rad/s；updown 为 m/s"))

    def test_trajectory_endpoints_reference_the_same_axis_set(self):
        endpoints = {entry["id"]: entry for entry in self.contract["endpoints"]}
        for identifier in ("R-IN-02", "R-IN-22", "R-IN-27", "M-09", "R-OUT-07"):
            self.assertEqual(endpoints[identifier]["axis_set"], "v3_dual_arm_updown")

    def test_rolling_hold_query_and_activation(self):
        entries = {entry["id"]: entry for entry in self.contract["endpoints"]}
        query = entries["R-IN-27"]
        self.assertEqual(query["ros_name"], "/rt/rolling/upper/query_state")
        self.assertEqual(query["type"], "control_msgs/srv/QueryTrajectoryState")
        self.assertEqual((query["kind"], query["qos"], query["external_type"]),
                         ("service", "Q_DEFAULT", True))
        self.assertEqual((query["producer"], query["consumers"]), ("rt_control", ["motion"]))
        self.assertNotIn("set_control_mode", entries["M-09"]["constraint"])
        self.assertIn("R-IN-27", entries["M-09"]["constraint"])
        self.assertEqual(entries["R-OUT-07"]["rate_hz"], [50, 100])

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
        document["axis_sets"]["v3_dual_arm_updown"]["joint_names"][-1] = "right_joint1"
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
