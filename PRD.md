# Shift — product requirements

**Status: working draft for the next playable build.** Momentum control is the design direction. The requirements describe how play should feel; the milestone proposes a course to test that feel.

## Player promise

**You control the trap. The skill is steering its momentum.** The boulder that would normally chase you is yours to drive. A banked turn is satisfying when you enter wide, keep your speed through the curve, and come out pointed where you intended. A wall is part of the course: clipping it at an angle should feel different from plowing straight into it. Hitting a victim pays off the line you chose several moments earlier.

The proposed first audience is someone opening the itch.io build with a keyboard and mouse for a short physics game. Their first run should teach them what to aim for; their second should let them try a better line.

## Playable loop

1. Pick a level from the title screen. Look around with the mouse and steer with WASD.
2. Read the next bend, build speed on the approach, and steer the weight you already have. Carry it around the bank or take a wall at an angle. Use the direction and speed you leave with to line up the next contact. Repeat this loop between targets as well as on the way to the first one.
   A slow brush past a victim is harmless; a fast hit counts once. A fallen body can affect the rest of the run.
3. Where a level offers a magnet pickup, collect it and hold left-click to pull toward magnets. Release to roll free. The power expires even if the player never pulls.
4. Defeat every victim to win. The victory orbit lets the aftermath keep moving. Click to follow the authored next level (or return to the menu); press R to replay. A playground with no victims stays playable without declaring victory.

## Design requirements

| Player need | What the build must do | Acceptance check |
| --- | --- | --- |
| Steer something heavy | Drive along the supporting surface, coast in the air, and keep the camera independent of ball spin. | Enter a ramp at speed: the ball follows the surface without a false crash. Roll off an edge: momentum carries through. |
| Shape a run through contact | Give the player room to choose an entry angle. A bank carries the turn smoothly; a hard wall hit interrupts or redirects the run. Place the next target where the exit line matters. | Take the same bend twice: hug the bank on one run and strike the outer wall on the other. Can the player tell which cost them speed and adjust their next approach to reach the victim? |
| Understand a hit | Speed changes wind and field of view; a qualifying impact drives shake and the struck surface's response. | Compare a smooth roll, hard stone landing, and metal hit. The roll stays quiet apart from movement audio; metal does not fracture like stone. |
| Know when magnetism is available | The reflective ball signals powered time, not active pull. Holding attracts; release, timeout, or overload lets the ball separate. | Collect a pickup without clicking, then hold and release beside a magnet. Release stops the pull without consuming the remaining time. |
| Recover from a missed line | A fall breaks the ball before it reaches any water, the camera eases to a stop over the break, and the player is prompted to press R. R or Restart Level starts a fresh attempt. | Roll off the course: the ball breaks above the water, the camera settles without a jolt, and the prompt appears. Press R: the pickup and victims are restored. |
| Know when the run is over | Count each defeated victim once. Show the result over live physics and offer a clear next action. | Finish the last victim, continue, then replay. Check the next destination and verify the new run starts with fresh counts. |

## Next playable milestone

**Proposal: build one bend worth replaying, playable from the browser title screen to victory.** In an existing objective level, lead a downhill run into a bank with a wall on the outside and a victim visible beyond the exit. Give the player enough approach distance to choose where to enter. Test the bend before adding another obstacle: does changing that one steering decision produce a different, understandable hit?

- **First minute:** give a new player sight of a target and enough room to change their approach before impact. Watch a first-time player without coaching: can they identify the target, take a deliberate line, and explain a miss?
- **Second attempt:** from victory or a miss, let the player restart and try a different line. Ask what they changed. “I started turning earlier” is stronger evidence of control than “it worked this time.”
- **Browser delivery:** test a cold load, first hit, first fall, and restart on the exported build. Record visible stalls and the corresponding load or hitch logs. A warm editor run does not establish browser performance.
- **Release presentation:** the title screen, itch page, and GitHub introduction should all show or describe the same playable action. A loading-screen minigame is an idea from the backlog, not a milestone requirement.

## Decisions to make

| Decision | Why it matters / proposed starting point |
| --- | --- |
| How much speed should an angled wall hit preserve? | Try a glancing approach and a near-square hit on the same wall. Tune for two distinct outcomes the player can anticipate and use on their next run. |
| Is magnetism the signature of the first level or a later twist? | Try the first slope without it. Introduce a pickup where pulling and releasing creates a visibly different route. |
| What tone should a victim hit convey? | Decide whether the aftermath should feel slapstick, ominous, or something else before commissioning character audio or standardizing victory presentation. |
| What counts as release-ready on itch? | Pick a reference browser/device, load and hitch budgets, and the smallest satisfying level sequence after profiling the slice. |

## Backlog

Ideas worth keeping, not commitments. Promote one into the milestone when it's chosen.

- **Juice:** more feedback on speed, hits, and victories, judged by whether it helps the player read the result of their steering.
- **Title screen, itch page, and GitHub write-up:** each should be strong on its own and show the same playable action (see Release presentation).
- **Loading-screen minigame:** something small to do while a level loads.
- **Web first-use stutter:** the level warm-up now draws off-camera materials too. Confirm on the exported build that no first-use hitch remains, using the `[load]`, `[warmup]`, and `[hitch]` logs to separate load time from shader compilation.
- **Speed-window tests:** headless autopilot runs that assert each objective level's victim is reachable within its intended band of entry speeds (see design.md - Terrain).

**Design references:** [design decisions](docs/design.md), [presentation style](docs/style.md), [level authoring](levels/README.md).
