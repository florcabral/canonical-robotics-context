# Context management rules

## Work in one lane

Select one active lane before gathering context: hardware and transport, ROS 2
bridge, CoE/SDO, snap packaging, snapd interface, or demo recording. Read only
the project map, source files, and bounded logs needed for that lane.

Do not load videos, snap artifacts, complete build directories, complete
terminal transcripts, or unrelated repositories into model context.

## Bound command output

Write large build, test, journal, VM, and recording output to a scratch file
outside the repository. Search that file and read only:

- the first actionable error;
- directly related context;
- the final status lines; and
- measurements required for the result.

Do not rerun an expensive command merely to recover output that is already in
the scratch file.

## Preserve milestone state

Before compaction, switching agents, or ending a milestone, preserve:

1. the objective and selected lane;
2. source repositories, branches, and commits;
3. hardware, VM, master, slave, and process state;
4. installed snap names, revisions, confinement, and interface connections;
5. decisions and rejected hypotheses;
6. changed files;
7. commands already run and their verified outcomes;
8. blockers and missing evidence; and
9. the next safe command or decision.

Keep observed results separate from expectations and hypotheses.

## Resume safely

After compaction or an agent handoff, treat stored software facts as context
but re-check live hardware, process, connection, and recording state before
performing a mutation. Never assume that a VM, bridge, recorder, EtherCAT
master, device node, or snap connection remained unchanged.

Use the lower-cost exploration agent for searches and log triage, the build
agent for implementation, and the EtherCAT debugging agent only after a
specific cross-component failure has been isolated.
