## Request 1: edit the matches page

1. We will change the matches page

   - Old: A page for matches and have all the matches in it, and each match opens up a page
   - New: We will name it rounds, and the page will have rounds, each round box looks like this

   ```
   -------------------------------------------
   |  [Round x]               [Date] [Time]  |
   |-----------------------------------------|
   |  [Status]                   [Progress]  |
   -------------------------------------------

   status -> [TBD, Scheduled, Playing Now, Finished]
   Progress -> e.g. if the round has 8 matches [5/8], if the round has 10 matches [1/10] and so on, it changes when the a match inside the round is finished.

   examples
   examples
   -------------------------------------------
   |  [Round 1]          [12 Oct] [5:30 AM]  |
   |-----------------------------------------|
   |  [Finished]                      [8/8]  |
   -------------------------------------------
   |                   EDIT                  |
   -------------------------------------------

   -------------------------------------------
   |  [Round 2]          [13 Oct] [7:00 AM]  |
   |-----------------------------------------|
   |  [Playing Now]                   [5/8]  |
   -------------------------------------------
   |                   EDIT                  |
   -------------------------------------------

   -------------------------------------------
   |  [Round 3]          [14 Oct] [5:30 AM]  |
   |-----------------------------------------|
   |  [Scheduled]                     [0/8]  |
   -------------------------------------------
   |                   EDIT                  |
   -------------------------------------------

   -------------------------------------------
   |  [Round 4]                 [TBD] [TBD]  |
   |-----------------------------------------|
   |  [TBD]                           [0/8]  |
   -------------------------------------------
   |                   EDIT                  |
   -------------------------------------------

   the edit button opens a floating window to choose the date and time and status for the round

   ```
2. In the round page at the top

   ```
   -------------------------------------------
   |               [Round 3]     [Edit icon] |
   -------------------------------------------
   |           [14 Oct] [5:30 AM]            |
   |-----------------------------------------|
   |  [Scheduled]                     [0/8]  |
   -------------------------------------------
   |                                         |
   .
   .
   .

   ```
3. In the round page, the rest of the page will have the matches in the round, the following is how each match card looks

   - status -> [TBD, Scheduled, Playing Now, Finished, Cancelled] the cancelled will mark the match as finished but won’t give any of the teams any points, so make sure it add up right in the full tournament calculations, mayed add a new col in the standings for cancelled matches, the col only appears if a match was cancelled, but if none were cancelled then just don’t add the col.

   ```
   -------------------------------------------
   |  [Scheduled]         [12 Oct] [5:30 AM] |  --> This takes the same data & time like the round but still can be edited again here
   |-----------------------------------------|
   |      Team 1        |       Team 2       |
   |------------------ V.S ------------------|
   |     Player 1       |      Player 3      |
   |     Player 2       |      Player 4      |
   |-----------------------------------------|
   |        EDIT        |     Add Results    |  --> both of them will open a floating window I will explain later
   -------------------------------------------
   ```
4. The buttons from the match card

   1. Edit button → Opens a floating window that has the status as drop down, date and time as a date and time pickers (using this format [12 Oct] [5:30 AM])
   2. add results button → Opens a floating window that has whatever the number of sets is, and lets the admin/editor input the scores, and based on the format of the tournament it should double check if the results are final, not that the user can input the results for each set alone, doesn’t have to input everything at once
      - the status is automatically changed to “playing now” if the admin/editor changed any scores from 0 | 0
      - the status then automatically changed to “Finished” if the 3 sets are done (must all 3 be done with a score that is done

   - For each set, it should be a drop down list based on the format (like the format stuff in the mixer tournament)
     - if it’s a best of 3 → the drop down has 0~2 for each team
     - if it’s a best of 5 → the drop down has 0~2 for each team
     - if it’s a first to win 4 → the drop down has 0~5 for each team
       - extra note, the score only can reach 5 if the other team has 4, so if the user inputs 5:3 or anything wrong and tries to press save, the app won’t allows it
     - if it’s a first to win 6 → the drop down has 0~7 for each team
       - extra note, the score only can reach 7 if the other team has 6, so if the user inputs 7:2 or anything wrong and tries to press save, the app won’t allows it

   ```
   - Example: the format is 3 sets and fisrt to win 6

   -------------------------------------------
   |    [Match 3]             [Playing Now]  | -> whatever the index of the match in this round is
   |-----------------------------------------|
   |      Team 1        |       Team 2       |
   |------------------ V.S ------------------|
   |     Player 1       |      Player 3      |
   |     Player 2       |      Player 4      |
   |-----------------Set 1-------------------|
   |      [  3  ]       |      [  6  ]       |
   |-----------------Set 2-------------------|
   |      [  7  ]       |      [  6  ]       |
   |-----------------Set 3-------------------|
   |      [  0  ]       |      [  0  ]       |
   |-----------------------------------------|
   |                   Save                  | -> As long as no invalid score for any set was added, it will save it
   -------------------------------------------

   - Example: the format is 3 sets and best of 3

   -------------------------------------------
   |    [Match 3]                [Finished]  | -> the status can be changed by the user anyway if the auto changes are not what the user wants
   |-----------------------------------------|
   |      Team 1        |       Team 2       |
   |------------------ V.S ------------------|
   |     Player 1       |      Player 3      |
   |     Player 2       |      Player 4      |
   |-----------------Set 1-------------------|
   |      [  2  ]       |      [  0  ]       |
   |-----------------Set 2-------------------|
   |      [  2  ]       |      [  1  ]       |
   |-----------------Set 3-------------------|
   |      [  0  ]       |      [  0  ]       | -> won't be played anyway bc the best is done, so when the user saves, the status will change to finished automatically
   |-----------------------------------------|
   |                   Save                  | -> As long as no invalid score for any set was added, it will save it
   -------------------------------------------
   ```
   - in the round page, the match card will change color when it is finished
