---
name: run-ethercat-master-scope-test
description: "Runs the real-hardware access-scope comparison for the snapd ethercat-etherlab interface. Use when validating that an all-master slot grants both EtherLab masters while a path-based slot grants only its selected /dev/EtherCAT device."
---

# Run the EtherCAT master scope test

## Outcome

Produce observed evidence for the access matrix of the two `ethercat-etherlab`
interface designs:

- the implicit slot allows a strictly confined consumer to query both masters;
- `master-one` allows only `/dev/EtherCAT1`;
- `master-zero` allows only `/dev/EtherCAT0`;
- no connection allows neither master.

This is a real-hardware test. Unit tests, simulated command output, missing
devices, or a classic/devmode consumer cannot establish the result.

## Safety

Run on a dedicated test host with two working EtherLab master character
devices. Before changing snap connections, replacing snapd, changing a gadget,
or using `sudo`, show the exact commands and get explicit user approval.

Record the initial `ighethercat:ethercat` connection before doing anything.
Continue only when it is already disconnected or the user explicitly confirms
that the existing connection belongs to this test. Never disconnect or replace
an unrelated pre-existing connection.

The bundled runner is read-only. It does not connect snaps, install packages,
replace snapd, or change host settings. Keep connection changes outside the
runner so every mutation is visible. After a probe failure, still perform the
approved disconnect and verify cleanup; do not use a `set -e` command block
that can skip cleanup.

Treat only this exact error for the requested node as an access denial:

```text
Failed to open master device /dev/EtherCATN: Permission denied
```

Missing devices, a missing CLI, an unexpected error, or a query of the wrong
node is a blocked or failed test, never evidence that confinement denied
access.

## Requirements

- `/dev/EtherCAT0` and `/dev/EtherCAT1` are character devices.
- An unconfined EtherLab `ethercat` CLI can query both masters as the same user
  that runs the confined probes.
- The test host reports strict snap confinement.
- The `ighethercat` snap is installed with strict confinement and declares an
  `ethercat` plug using `interface: ethercat-etherlab`.
- The host is running the intended snapd build for the design under test.
- Design B has gadget slots named `master-zero` and `master-one`, mapped to
  `/dev/EtherCAT0` and `/dev/EtherCAT1`. The gadget snap name defaults to `pc`.

If the host CLI is not named `ethercat` or is not on `PATH`, set
`HOST_ETHERLAB_CLI` to its absolute path. A path under `/snap/bin` is not an
unconfined baseline and the runner rejects it.

## 1. Locate the runner and capture the starting state

Run the bundled script from this skill directory, or replace `<skill-dir>` with
the absolute path to this skill:

```bash
runner="<skill-dir>/scripts/test-ethercat-master-scope.sh"
snap connections ighethercat
snap version
snap list ighethercat
```

Save the output in a scratch directory outside the repository. Record the
snapd build or commit being tested, the interface design, the gadget snap name,
and whether the plug starts disconnected.

## 2. Run preflight for each snapd build

Run preflight after installing each design's build and before requesting
approval for connection changes:

```bash
bash "$runner" preflight
```

Preflight must exit zero. It verifies both device nodes, the unconfined CLI,
strict host confinement, strict consumer confinement, and successful
unconfined queries of master 1 and master 0. Exit status 2 means the test is
blocked; report every `BLOCKED` line and stop without changing connections.

Run the disconnected probe next:

```bash
bash "$runner" disconnected
```

Both confined queries must fail with the exact permission-denied error. If they
do not, stop and investigate before connecting anything.

## 3. Test design A: implicit all-master slot

After explicit approval, run each command separately:

```bash
sudo snap connect ighethercat:ethercat :ethercat-etherlab
bash "$runner" all
sudo snap disconnect ighethercat:ethercat :ethercat-etherlab
bash "$runner" disconnected
```

The `all` phase passes only when confined queries of both master 1 and master 0
succeed and identify the requested master. Disconnect even if the `all` probe
fails, then run `disconnected` to verify cleanup.

## 4. Test design B: one path-based slot at a time

Set the gadget snap name if it is not `pc`:

```bash
gadget=pc
```

After explicit approval, test `master-one`, clean up, then test `master-zero`:

```bash
sudo snap connect ighethercat:ethercat "$gadget:master-one"
bash "$runner" master-one "$gadget"
sudo snap disconnect ighethercat:ethercat "$gadget:master-one"

sudo snap connect ighethercat:ethercat "$gadget:master-zero"
bash "$runner" master-zero "$gadget"
sudo snap disconnect ighethercat:ethercat "$gadget:master-zero"

bash "$runner" disconnected
```

If either probe fails, do not connect the other slot until the active test
connection has been disconnected. The runner checks the exact connected slot,
so a pass cannot come from accidentally testing the other path.

## 5. Report observed results

Report expected and observed outcomes separately:

| State | Expected master 1 | Expected master 0 |
| --- | --- | --- |
| Disconnected, either build | Denied | Denied |
| Design A implicit slot | Allowed | Allowed |
| Design B `master-one` | Allowed | Denied |
| Design B `master-zero` | Denied | Allowed |

Include:

1. snapd version plus build or commit for each design;
2. consumer snap revision and confinement;
3. device-node metadata and the unconfined baseline results;
4. the connected slot and each confined command's output and exit status;
5. a four-row observed matrix marked pass, fail, or blocked;
6. cleanup verification and the final connection state;
7. anything not tested, especially write access or behavior with attached bus
   equipment.

The central comparison is whether design B denies master 0 while still allowing
master 1, whereas design A allows both. Do not claim that the test evaluates
write access: every probe uses the read-only `--master N master` query.
