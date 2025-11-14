**Please analyze the following problems and requests, understand them, think about them, create a detailed plan, revise the plan, validate it and organize it, then start coding, make sure to have a detailed plan with phases and steps, and never move from a step to the next until you finish the current step**

## Problem 1: Team info edit

* The editing icon should be inside the team page on the top right corner not on the team card in the tournament page
* when I change the team info, I only see the change in the standings, I need to see it everywhere, that includes
  * team name in the match history part of other teams
  * round card in the main tournament page
  * round page
  * standings page
  * it must change everywhere

## Problem 2: I can’t see the password in the share floating window

* make sure that the admin and editors can see the password in the share floating window

## 3: Join screen, Biggest problem: You still left me 2 join buttons, so there are 2 join pages in the homepage (which are join team tournament and join mixer tournament), they should be only one button for "Join Tournament"

* I asked you to merge the join tournaments screens, I need you to do that for real this time, make sure that it can take 6 digits or 8 digits exactly like each of the 2 screens can, but make sure this time it can understand the difference, and let the user join based on that
* Recommended steps:
  * User types his code into the input code field (either 6 digits of 8 digits) and the password (if there’s any) then press join
  * The app should read whether it’s 6 or 8,
    1. if 6 then it continues that it’s a mixer
       * it checks if the game exists, if yes then checks if the tournament has a password, if yes then check if yes lets him in as editor if he entered the right passsword, if pw is wrong it tells him to check his pw or join as a viewer, if he didn’t enter a pw then join either as a viewer or editor based on the tournament config
       * if the game doesn’t exists it tell him to check the pw
    2. if 8 then it’s a team tournament
       * First put a dash in the middle bc this is how the codes are [RJK15HCS → RJK1-5HCS]
       * check if the tournament exists
       * rest of the steps are same as mixer, just check passwords and type of guest
