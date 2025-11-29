
## Small Problem

- I still get a "validation errors: round robin with more than 16 teams not recommended", which I don't want to see, remove it and let the user create the tournament even if it has more that 16 teams (up to 32)

## Big problem that you must analyze it really well, analyze all pages, all rules, all mechanisms before you code the solution

- I still get the following when I try to join a team tournament

"""D/InsetsController( 4629): show(ime(), fromIme=true)
E/libEGL  ( 4629): called unimplemented OpenGL ES API
D/EGL_emulation( 4629): app_time_stats: avg=245.24ms min=46.36ms max=503.23ms count=6
W/Firestore( 4629): (25.1.4) [Firestore]: Listen for Query(target=Query(teamTournaments/Y6WM-F3T2 order by __name__);limitType=LIMIT_TO_FIRST) failed: Status{code=PERMISSION_DENIED, description=Missing or insufficient permissions., cause=null}
E/libEGL  ( 4629): called unimplemented OpenGL ES API"""

- I get this on the phone screen """Failed to join tournament:
  [cloud_firestore/permission-denied]
  The caller does not have permission
  to execute the specified operation."""

## Problem that you didn't solve, I created a team tournament and didn't find it in the history, check that after you finish the previous problems
