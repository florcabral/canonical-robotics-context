# EtherCAT demo project map

Use this map to select sources. Verify the current checkout because repository
names, snap names, and interface names have changed during the project.

## Shared hardware and history

`AGENT-HANDOFF.md` at the EtherCAT workspace root records the physical setup,
the IgH/SOEM debugging history, the 5000 us receive-timeout finding, VM
passthrough constraints, and hardware gotchas. Read only the sections needed
for a failed gate.

The host provides the EtherCAT master, NIC driver, and `/dev/EtherCAT0`.
Userspace applications and libraries are packaged in the snaps.

## ROS 2/PDO demo

Historical implementation and recording project:

- repository: `ros2-ethercat-snap`;
- historical snap name: `ethercat-ros2-bridge`;
- interface in the recorded artifact: self-provided `custom-device`;
- recording scripts:
  - `AUTOMATED-RECORDING-DEMO.sh`;
  - `OBS-RECORDING-CONTROLLER.sh`;
  - `DIAL-ONLY-RECORDING.sh`;
- runbooks:
  - `demo-steps.md`;
  - `reproducibility-guide.md`.

The full demonstration reads the two physical EasyCAT potentiometers through
PDOs, publishes them as `easycat_analog_0` and `easycat_analog_1` in
`/joint_states`, and plots them alongside a physical camera view.

Current renamed/migrated snap project:

- repository: `simple-ethercat-driver-ros2`;
- snap name: `simple-ethercat-driver-ros2`;
- the recipe has been migrated away from the self-provided `custom-device`;
- it must be rebuilt and physically revalidated with the intended snapd
  interface before its recording can be described as new-interface evidence.

Recording scripts in the historical project may still contain the historical
snap name. Check this before combining them with a rebuilt renamed artifact.

## CoE/SDO demo

Implementation and recording project:

- repository: `ethercat-easycat-testing-repo`;
- consumer snap: `ighethercat`;
- firmware profile: EasyCAT rev 2 with CoE/SDO;
- high-level recording entry point: `START-SDO-RECORDING.sh`;
- direct recorder: `DIRECT-SDO-RECORDING.sh`;
- live sequence: `AUTOMATED-SDO-RECORDING.sh`;
- cyclic dashboard: `master_app/test_easycat_sdo`;
- implementation notes: `COE-SDO-IMPLEMENTATION.md`.

The SDO demo discovers the dictionary, reads the live cycle counter, writes
and reads back `0x2000:00`, runs cyclic PDO traffic concurrently, and restores
the expected final object value. It is intentionally a different proof from
the ROS 2 visualization.

The rev-1 firmware used by the ROS 2 recording reports no mailbox protocols.
It cannot run this demo.

## IgH CLI snap

`ethercat-snap` contains the `ighethercat` userspace-only snap recipe. It
packages the IgH CLI without kernel modules. Verify its current plug
declaration and the installed snap's confinement before an SDO take.

## Snapd EtherCAT interface

`my-snapd-fork/snapd` contains the in-progress built-in interface work. The
current prototype is named `ethercat-etherlab`; older consumer worktrees may
still contain `ethercat`, and the first recorded ROS 2 artifact used
`custom-device`.

For new-interface validation, all four layers must agree:

1. the built-in interface present in the host snapd;
2. the consumer recipe;
3. the installed snap metadata; and
4. the live plug-to-slot connection.

The specialized `test-ethercat-master-scope.sh` runner in `my-snapd-fork`
compares all-master and per-master interface designs. Use it only when that
design comparison is the task; it is not the demo recorder.
