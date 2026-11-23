# Kid playtest script and survey (3 to 5 players)

Card 2ab5c6. Owner: Daniel runs the session. Claude prepares the build and reads the results. This script is for the first session of the game with real players aged 8 to 14. It tests one game and one reward moment. It takes 30 minutes for each player.

Telemetry and the Studio tools cannot show fun, clear screens or fair controls (`docs/cards/live-telemetry.md`, "What telemetry cannot tell us"). Only a real player on a real device shows these.

## Rules for the session

1. Get a parent or guardian to agree before the child plays. Tell the parent what you record: the screen, the voice and the answers. Do not record the face.
2. Use the child's own device and the child's own account, or a test account that you create. Do not ask for a password. Do not ask for a real name, age, school or address.
3. Write a player code (P1 to P5) on every note and file. Do not write the real name in any file.
4. Do not tell the child what to press. Say "Play like you do at home". Stay quiet unless the child asks for help for 20 seconds in a row.
5. Stop at once if the child wants to stop. Say thank you.
6. Keep the files on your own computer. Do not post them in a public place.

## Before the session (Claude and Daniel, 15 minutes)

1. Pick one game for the session. Use a game that has changed since the last playtest.
2. Pick the one reward moment to watch. Use the first prize spin, or the first win in the chosen game.
3. Make sure the published build holds the change. Run the sync check in `scripts/studio/README.md`. Daniel publishes the place.
4. Test that the screen recording works on the device before the child arrives. Do a 10-second test and play it back.
5. Print or open the survey (below). Open a blank notes file for each player.

## The session (30 minutes for each player)

| Minutes | Step | What you do | What you write down |
| --- | --- | --- | --- |
| 0 to 3 | Welcome | Say hello. Explain that the game is the test, not the child. Start the screen recording. | Player code, device, age band (8 to 10, 11 to 12, 13 to 14) |
| 3 to 8 | First session | Say "Join the game and play like you do at home". Do not help. | The time to the first action. Where the child stops or looks lost. |
| 8 to 18 | One game | Say "Try the game at the table". Watch the chosen game. | Number of tries. What the child says. Where the hands stop on the screen. |
| 18 to 23 | One reward moment | Watch the chosen reward moment. Do not talk. | Smile, shout, shrug or nothing. Did the child say what they won? |
| 23 to 28 | Survey | Stop the recording. Ask the five questions below. Write the answers in the child's own words. | The answers |
| 28 to 30 | Thank you | Say thank you. Save the recording as `P<n>-<date>.mp4`. | Anything the child asked |

## The survey (5 questions)

Ask each question out loud. Use the child's words in the notes. Do not explain the question twice.

1. Show me your best moment in the game. What happened? (Open question. It finds the fun.)
2. Was there a moment when you did not know what to do? Where? (It finds the unclear screens.)
3. How did you feel when you got the prize? Pick one: bored, fine, happy, very happy. (A feeling scale for the reward moment.)
4. Do you want to play this game again tomorrow? Why or why not? (A retention signal. Write the reason.)
5. What is one thing you want to change? (An open change request.)

Also write down two facts without a question: did the child finish the game, and did the child ask for help.

## Screen recording

Use the recording tool of the device. Phones record in the video format of the phone.

1. On an iPhone, open the Control Center and press Record. On an Android phone, use the screen recorder in the quick settings. On a PC, use the built-in game recorder.
2. Turn on the microphone for the child's voice. Turn off the camera.
3. After the session, copy the file to the folder `reports/playtest-kids/<date>/` on the computer of Daniel. This folder is not in git.
4. Tell Claude the folder path and the player codes.

## How Claude reads the results

Claude reads three inputs for each player: the notes file, the survey answers and the recording.

1. Claude turns the recording into frames with `scripts/frames-from-video.mjs` (card 3c72ea). The tool writes one PNG about every 2 seconds and a contact sheet for each player.
2. Claude reads the contact sheet and looks at the frames at the stop points that Daniel wrote down. Claude does not guess feelings from faces. The recording has no face.
3. Claude makes one table. Each row is a finding. The columns are: finding, players, evidence and severity. Evidence is a frame, a note or an answer. Severity is blocks play, slows play or polish.
4. A finding that shows in 2 or more players is a real finding. A finding in one player is a note. Claude marks which is which.
5. Claude writes the results to `docs/reviews/playtest-kids-<date>.md` in STE style. It runs `python scripts/ste-lint.py` on the file.
6. Claude gives each real finding to the product owner. The product owner decides if it becomes a requirement. Claude does not change the game from a single note.

## What this script does not do

- It does not measure frame rate. Use `docs/phone-test.md` for the performance numbers.
- It does not replace the numbers from telemetry. Use both.
- It does not collect personal data. If a child says personal information, do not write it down.

## Open items

- Daniel decides how many players to ask first (3 or 5) and where to find them.
- The recording step depends on the tool in card 3c72ea. Until then, Claude reads the notes and the answers only.
