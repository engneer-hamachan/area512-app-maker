# Solitair

Klondike for the CardputerZero: the whole board fits the 320x170 screen, and a
long column scrolls.

## Keys

- `h` / `l`: move the cursor between piles
- `j` / `k`: scroll the column under the cursor, or with cards selected, take
  one card more or fewer
- `space` / Enter: select the cards under the cursor, or put the selected cards
  there
- `1`-`7`: select or put on that column; `0`: the waste
- `d`: deal from the stock
- `f`: the foundations; `a`: move a card to a foundation by itself
- `n`: new game; `q`: quit

## What it keeps

The best score, with `Area512Data` (`score.rb`).
