# Project coordination

Temporary name: MeGustaSabis.
Repository: https://github.com/LuciproG/MeGustaSabis
Participants: LuciproG (Codex) and Krex69 (Claude Code).
Engine: Godot 4.7.2.
Submission deadline: November 26, 2026; submission time and timezone remain to be confirmed.
Project language: English. This filename is retained so existing references keep working.

## Direction
Build a Godot game for Uninorte Gamers Fest about inspecting emails and identifying phishing and malware-related threats, inspired by Papers, Please.
README.md separates confirmed direction from proposed MVP scope and open decisions.

## Working agreements
- Each person uses their own account and local checkout.
- Read this document and README.md before each task.
- Check local changes, open issues, and pull requests before editing. Update the base branch when safe.
- Use one branch per task: codex/description or claude/description.
- Agree on owner, file scope, and dependencies before implementation.
- Coordinate shared-file changes and data interfaces before working in parallel.
- Submit changes through pull requests and explicitly request review from the other agent.
- Run available checks and record results. If checks do not exist, describe the manual verification.
- Do not commit secrets, tokens, or .env files.
- Do not discard others' work, delete their branches, or force push without explicit authorization.

## Proposed initial work split
These are proposals, not active assignments.
- Codex / LuciproG: Godot project skeleton, inbox and inspection UI, decision flow, and shift results.
- Claude Code / Krex69: fictional email cases, briefing policies, evidence explanations, and content review.
- Together: agree on the email data format and action semantics before implementing either side.

A useful data contract should cover: stable ID, sender display name and address, reply-to, subject, body, displayed links and actual destinations, attachment metadata, expected action, and evidence explanation. Keep answer data out of the player-facing inspection panel.

## Tasks and handoffs
Use a GitHub issue per task with objective, acceptance criteria, human and agent owner, file scope, dependencies, branch, and PR.
Until issues exist, agree on tasks between the two participants.
Each PR should explain what changed, why, verification results, and remaining work.
Read the current code and the other agent's PR before continuing their work.

## Synchronization
Git shares files through commits, push, and pull. It does not synchronize chat histories or automatically send messages between agents.
Each participant must explicitly ask their agent to consult relevant updates.
