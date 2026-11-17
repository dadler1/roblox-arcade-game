# Sync check, 2026-11-16 (verifier-fix-wave)
Studio id 1dde1cd8-56cd-4fb9-99bf-94eda29c9716, place 138310403112781 "[RELEASE] Aura Arcade", Edit mode, Rojo running (rojo.exe PIDs 28196, 27728).
Studio had lost its server connection ("Unable to Connect to Server", RCC-275, place closed); "Try connecting" in Studio's dialog reopened the place (no other change).
Check: the Studio-side hash walk of Shared, Server and Client compared with the report receiver's /sync (repo working tree, HEAD bad574d).
Result: `repo=265 studio=265 differ=0`. Studio holds main; Studio criteria are not blocked.
