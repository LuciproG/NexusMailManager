# MeGustaSabis

Temporary project name.

A Godot game for Uninorte Gamers Fest, built around the event's cybersecurity theme. Inspired by the inspection and decision-making loop of Papers, Please, players read emails and identify phishing attempts and other malware-related threats.

## Confirmed direction
- Engine: Godot 4.7.2.
- Project language: English.
- Submission deadline: November 26, 2026 (submission time and timezone to be confirmed).
- Main activity: inspect emails, evaluate evidence, and decide how to handle them.
- Team: LuciproG using Codex and Krex69 using Claude Code.

## Proposed first playable version
The player works through one short shift as an email security analyst.
1. Read a policy briefing and open the inbox.
2. Inspect a message's sender, reply-to address, body, actual link destinations, and attachment metadata.
3. Choose Deliver, Quarantine, or Escalate.
4. Receive feedback explaining the evidence and policy behind the expected decision.
5. Finish the shift with a results summary.

Start with one desktop screen and 8–10 handcrafted emails: legitimate messages, credential phishing, suspicious attachments, and an ambiguous case suitable for escalation. Threats may overlap: a phishing email can also carry a malicious attachment.

All messages and attachments are fictional game data. Links and attachments are simulated inspection elements.

## Proposed scope boundaries
Defer real inbox integration, networking, procedural generation, complex progression, and multiple shifts until the core loop works.

## Open decisions
- Scripting language.
- Submission time, timezone, and target platform.
- Visual style and tone.
- Final title and division of implementation work.

## Collaboration
Read [COORDINACION.md](COORDINACION.md) for the workflow. Each agent has its own entry point: AGENTS.md for Codex and CLAUDE.md for Claude Code.
