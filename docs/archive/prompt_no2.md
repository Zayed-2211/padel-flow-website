**Please analyze the following problems and requests, understand them, think about them, create a detailed plan, revise the plan, validate it and organize it, then start coding**

# A. Small Requests

## 1: edit the tournament page

* The tournament title should be the only thing in the top of the tournament page
* Remove the code from the top of the page
* The share button at the top should open a floating window that has

  1. the code and a copy icon next to it that copies it
  2. the password (only if you’re an admin/editor) that is starred and an eye icon next to it that you can press and view the password

  * this is kinda like the share thingy in the mixer tournament

## 2: Font sizes and styles should be better

* when I used a tablet, the fonts were too small, I need them to be sizable based on the screen size, just needs to get a bit bigger
* the fonts in general needs to be better to not overflow and sizable, maybe I’ll input a too long team name, so the app should handle that with no overflow and still be able to see it without breaking anything
* I need bigger fonts for the stuff in the overall statistics in the team page, it’s hard to see them

## 3: Password gets deleted when I go edit something else

* When I type a password, and then change sth else in the creation team tournament screen, I find that the password is deleted and I have to insert it again later

---

# B. Main Requests

## 1: Add the option to edit teams info

* Make it an access to the admin/editor only
* Make them able to change the team name and names of players
* It should be from the team screen (a pen icon for edit, and it opens a nice floating window for editing)

## 2: Edit team number steps in the team tournament creation screen

* I want the +/- buttons in the round robin and knockouts to move in +2 or -2 steps, so it will always be an even number

## 3: Join screen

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

## 
    4: Make sure that each edit is synced to the database and directly syncs automatically on all users devices who have the tournament opened on their screens
