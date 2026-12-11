---
name: record-ethercat-demo
description: "Checks, rehearses, records, and validates the physical EasyCAT demonstrations. Use when asked to verify demo readiness, run or record the ROS 2/PDO bridge demo, run or record the CoE/SDO CLI demo, or repeat either demo after changing its snap packaging or EtherCAT interface."
---

# Record an EtherCAT demo

## Outcome

Produce one verified recording of a selected physical EasyCAT demo. Do not
start recording until the hardware, EtherCAT master, strict snap, interface
connection, application data path, capture inputs, and cleanup path have all
passed their checks.

This skill supports two profiles:

| Profile | What it proves | Expected hardware |
| --- | --- | --- |
| `ros2-bridge` | Live PDO values from two physical dials reach the strict ROS 2 snap, `/joint_states`, and PlotJuggler | EasyCAT rev 1, 32-byte input and output process images |
| `sdo` | The packaged IgH CLI discovers the CoE dictionary, performs an SDO write/read-back, and runs cyclic PDO traffic concurrently | EasyCAT rev 2 with CoE/SDO firmware |

It also supports three modes:

- `check`: run read-only readiness checks and report blockers;
- `rehearse`: exercise the live data path without recording;
- `record`: run the checks, rehearse only when needed, execute the established
  recorder, and validate the resulting video.

If the profile or mode is not clear from the request, ask before running
anything. Never run both profiles merely because both are available.

## Project map and context discipline

Read [references/project-map.md](references/project-map.md), then inspect only
the files for the selected profile. Do not load every EtherCAT repository,
historical log, or runbook into context.

Use the current checkout rather than remembered paths:

1. Locate a ROS 2 recording project by
   `AUTOMATED-RECORDING-DEMO.sh` or `DIAL-ONLY-RECORDING.sh`.
2. Locate an SDO recording project by `START-SDO-RECORDING.sh` and
   `AUTOMATED-SDO-RECORDING.sh`.
3. Locate the snap recipe associated with the selected demo.
4. Record the repository commit, recipe snap name, recording script, and
   output path before running the demo.

Do not silently mix a recording script from one checkout with a snap artifact
from another. Several historical scripts contain fixed snap names.

## Safety and authorization

Use a dedicated test host or VM. Before installing or refreshing a snap,
connecting or disconnecting an interface, restarting a service, loading a
kernel module, changing a NIC binding, flashing firmware, or using `sudo`,
show the exact commands and obtain explicit approval.

The `sdo` recording writes object `0x2000:00` on the physical slave before
restoring its expected final value. State that mutation and obtain explicit
approval before `rehearse` or `record` mode. Read-only SDO discovery and
uploads are allowed in `check` mode.

Confirm that camera capture is intended and that the frame contains no
sensitive material. Do not start a recorder when OBS, FFmpeg, another demo, or
an unrelated EtherCAT application is already using the required resource.
Only stop processes started by this run. Existing recording scripts that use
pattern-based cleanup must run on a dedicated test environment with no
unrelated matching processes.

Capture the initial snap connections, slave state, running demo/recorder
processes, and SDO value when applicable. A successful run must either restore
that state or report the intentional difference.

## 1. Static readiness gate

Before touching hardware:

1. Resolve the selected project and recording entry point.
2. Run `bash -n` on the entry point and every shell script it invokes.
3. Read the scripts' required commands and devices; check those exact
   dependencies with `command -v` and `test`.
4. Verify that the configured output directory is writable and has enough
   free space for a new take based on the most recent comparable recording.
5. Check for active lock files and processes. Distinguish an active run from a
   stale lock before removing anything.
6. Inspect the snap recipe and compare its snap name with names fixed or
   defaulted in the recording scripts.

Stop on a mismatch. Do not edit the recipe, rename a snap, or patch a recorder
as an incidental part of making a take.

## 2. EtherCAT and strict-confinement gate

Run read-only checks first and retain their output:

```bash
snap debug confinement
stat /dev/EtherCAT0
snap list
snap connections <snap-name>
```

Require:

- strict host confinement;
- `/dev/EtherCAT0` to be a character device;
- the expected consumer snap to be strict, not classic or devmode;
- the expected interface plug to be connected;
- the packaged CLI to access the device as the normal user; and
- the expected physical slave to be visible.

Inspect the recipe's declared interface and the installed connection rather
than assuming an interface name. This project has used:

- `custom-device` for the historical ROS 2 recording;
- `ethercat` during an intermediate migration; and
- `ethercat-etherlab` in the current snapd interface work.

If the purpose is to validate the new interface, require the recipe, host
snapd, installed snap metadata, and connection to agree on the expected new
name. Confirm it exists with:

```bash
snap interface <interface-name>
```

Do not fall back to `custom-device`, classic confinement, `sudo snap run`, or
direct host access to make the demo pass. A recording made through a historical
interface may be useful, but label it as historical and never present it as
validation of the new interface.

## 3. Shared physical-system gate

Verify the master is attached to the NIC wired to the EasyCAT, the link is up,
and frame counters do not show a transport failure. Confirm that the slave
identity and revision match the selected profile.

Known failures must remain distinct:

- no `/dev/EtherCAT0`: host master or module setup is incomplete;
- `Waiting for device(s)`: wrong NIC binding, missing driver attachment, or a
  module-load race;
- no slave over a bridged VM network: use the validated physical/USB
  passthrough setup instead;
- SII read failures on the validated USB adapter: check the known 5000 us IgH
  receive-timeout requirement;
- rev 1 selected for `sdo`: that firmware has no CoE mailbox and cannot run
  the SDO demo;
- rev 2 selected for `ros2-bridge`: do not assume its process image is
  interchangeable with the validated rev-1 demo.

Report the gate as blocked rather than treating a missing device, missing
mailbox, or transport failure as a confinement result.

## 4. Profile gate

### `ros2-bridge`

Require the exact environment used by the selected recorder:

- SSH access to the Ubuntu 26.04 target when the recorder uses a VM;
- any non-interactive remote privilege check required by that script;
- the ROS content snap and demo snap installed;
- the EtherCAT and ROS content plugs connected;
- the packaged CLI reporting the expected IgH version and rev-1 slave;
- the bridge able to reach Operational with WorkingCounter 3/3;
- one complete `/joint_states` message containing `easycat_analog_0` and
  `easycat_analog_1`;
- PlotJuggler on ROS domain 0 with both positions configured;
- the expected PlotJuggler window visible to the capture method; and
- the requested camera device available.

For `rehearse`, start the bridge, wait for a complete message, have the operator
move each dial independently, confirm the matching value changes, and stop the
bridge through its normal cleanup path.

For `record`, prefer the highest-level self-contained entry point in the
project:

- use `DIAL-ONLY-RECORDING.sh` for the established direct FFmpeg capture of
  PlotJuggler plus the physical camera;
- use the full `AUTOMATED-RECORDING-DEMO.sh` and
  `OBS-RECORDING-CONTROLLER.sh` flow only when its capture terminal, FIFO, OBS
  WebSocket configuration, and scene have already passed their own preflight.

Never start the full runner by itself: its shutdown protocol waits for the
recording controller to finalize the video.

### `sdo`

Require:

- a strictly confined `ighethercat` snap with its EtherCAT plug connected;
- read/write access to `/dev/EtherCAT0` through that connection;
- `snap run ighethercat.ethercat slaves` to show the rev-2 slave in PREOP;
- SDO Information discovery to expose the expected dictionary;
- read-only uploads of `0x2000:00` and `0x2001:00` to succeed;
- the cyclic `master_app/test_easycat_sdo` dashboard to exist and be
  executable;
- the capture terminal, FFmpeg/OBS dependencies, display, and optional camera
  required by the selected entry point; and
- no other application to own the master.

After mutation approval, use the repository's highest-level launcher:

```bash
./START-SDO-RECORDING.sh
```

The current launcher delegates to the direct FFmpeg recording path. Do not
bypass it by calling the live SDO runner alone, because the runner waits for a
recording-finalized marker before exiting.

## 5. Recording execution

Immediately before recording:

1. Repeat the shortest checks that can change between rehearsal and capture:
   device, slave, snap connections, camera, display/window, recorder process,
   output path, and available space.
2. Print the selected profile, interface, snap revision, source commit, capture
   method, destination, and expected physical actions.
3. Run exactly one recording entry point and preserve its exit status and log.
4. Follow the on-screen dial or SDO cues; do not inject unrelated diagnostics
   into the captured terminal.
5. Let the controller finalize the video before stopping the bridge or demo.

Do not automatically retry a failed physical take. Clean up, identify the
failure, and ask before another take.

## 6. Validate the take

A zero exit status or non-empty file is insufficient. Verify:

1. `ffprobe` can read the finalized file and reports a plausible duration,
   video stream, dimensions, and frame rate.
2. The output was created by this run, not selected from an older recording.
3. Start, middle, and end frames are non-black and show the intended sources.
4. For `ros2-bridge`, the take visibly correlates physical dial movement with
   the corresponding A0/A1 visualization.
5. For `sdo`, the take shows discovery, write/read-back equality, concurrent
   cyclic traffic, and the final pass summary.
6. The post-run slave state, snap connections, bridge/recorder processes, and
   SDO value match the required cleanup state.

Generate a SHA-256 checksum only after these checks pass.

## 7. Report

Return:

- profile and mode;
- source repository and commit;
- snap name, revision, confinement, and interface connection;
- host/VM and slave identity;
- preflight and rehearsal results;
- recording path, duration, size, resolution, and SHA-256;
- post-run cleanup checks;
- any unverified claim or historical component.

Use `PASS`, `FAIL`, and `BLOCKED` precisely. Never claim that a ROS 2 recording
validates SDO, that an SDO recording validates `/joint_states`, or that a
historical `custom-device` recording validates the new EtherCAT interface.
