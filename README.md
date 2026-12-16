# MathQuest

MathQuest is a Flutter / Dart maths learning game for Grades 1–6.

## Run locally

```sh
flutter pub get
flutter run
```

The initial implementation includes the onboarding and UI-only account flow,
three-step child profiles, course journey map, Rank/Profile/Settings screens,
Math Snap, Number Builder, Combo Forge, Grid Hunt, Math Array, Number Leap,
Pizza Party, Slot Wars, Fraction Clash, Fair Share, Factor Frenzy, Decimal
Dash, Math Bingo, Ice Trail, local progress, course mastery gates, and a
testable performance recommendation engine. Each course has its own themed
journey map and shows only that course's game nodes.
Progress is stored locally with
`shared_preferences`. Authentication, social sign-in, leaderboards, and
subscriptions are marked as future backend integration points.

## Animations

Navigation routes use a short fade-and-slide transition with `go_router`.
Journey-map game nodes use `flutter_animate` for a subtle fade-and-rise
entrance. Number cards lift slightly when selected, and the Home coin total
animates when rewards change. New card faces fade and scale in, answer feedback
slides in (with a gentle shake for incorrect answers), and result stars pop in.
Journey-node icons and status labels animate when progress changes. These
effects respect the device's reduced-motion setting.

## Grid Hunt

Grid Hunt is a continuous, turn-based addition game for one child against Prof
Penguin. Link neighboring cards on the 3×3 board and release to submit the sum;
wrong sums clear the selection without a penalty. A successful player claim
earns 8 XP and 12 coins, then Prof Penguin thinks for a moment and visibly
claims a matching pair if one is available. The next target is chosen from the
current board so the player always has a solution. There are no timers, hints,
attempt limits, or end-of-game screen.

Easy deals 1–5, Medium 2–9, and Hard 2–10. The selected difficulty is saved per
player profile. Replacement cards are always 1–5. Each successful claim records
three stars as a best result and adds one card to the player's score.

## Math Snap

Math Snap is a five-round race against Prof Penguin. Each puzzle deals the
digits 0–9 once, chooses a target that has at least one valid two-card answer,
and validates every mathematically correct pair for the selected operation.
Easy uses addition, Medium multiplication, and Hard lets the player choose
either. Wrong snaps cost 0, 1, or 2 coins respectively; a correct player snap
earns 12 coins. Prof Penguin's reaction delay and accuracy increase by level,
and the correct combination is shown after each round is decided. Difficulty
is saved per child profile.

Online Player vs Player is not enabled. TODO: connect a backend session service
that distributes the identical puzzle to both devices and determines the first
valid submission by server receipt order. The client does not simulate or claim
authoritative two-device multiplayer.

## Number Builder

Number Builder is a solo, untimed, five-round place-value game. Easy builds a
two-digit number; Medium and Hard build three-digit numbers. Easy and Medium
ask for the smallest or largest number, while Hard can also ask for the number
closest to a three-digit target. Each puzzle deals five unique digit cards.
Leading zero is rejected, every arrangement is evaluated against all legal
numbers, and equally close answers are accepted. An optimal answer awards 8 XP
and 12 coins. Difficulty is saved per child profile.

## Combo Forge

Combo Forge is a solo, untimed, five-round expression-building game using
single-digit cards. Easy allows addition and two operands, Medium allows
addition/subtraction and up to three operands, and Hard allows all four
operations and up to four operands; Hard answers must include multiplication.
Expressions use standard operator precedence, and division must produce a
whole-number intermediate result. The target is generated from a valid
expression in the level's range, and the result is hidden until submission.
Correct answers add 10 game points and award 8 XP and 12 coins; incorrect
Medium/Hard submissions deduct one/two game points, not wallet coins. Difficulty
is saved per child profile.

## Math Array

Math Array is a solo, untimed Course 1 multiplication game. The child counts
rows or equal groups first, then items in one row, and builds the ordered
equation with a digit pad. Easy has 6 rounds, Medium 8, and Hard 10; Hard hides
some rows while preserving equal groups. Each puzzle uses a unique valid fact
for its level and accepts only the rows-first factor order. Each round permits
two attempts; a correct round awards 8 XP and 12 coins. One non-answer hint per
round costs 3 coins. New child profiles start with 20 wallet coins.

## Number Leap

Number Leap is a solo, untimed Course 1 skip-counting game. Each sequence uses
one consistent addition or multiplication pattern, and children enter one or
more missing numbers using the digit pad. Easy has 6 rounds and uses +2/+3;
Medium has 8 rounds and uses +2/+3/+4 and ×2/×3/×4; Hard has 10 rounds and
adds +5/×5, with up to two blanks. Generated values stay at or below 45, and
the visible numbers uniquely identify the pattern. Each round permits two
attempts; a correct round awards 8 XP and 12 coins. One non-answer hint per
round costs 3 coins.

## Pizza Party

Pizza Party is a solo Course 1 fraction game with eight rounds per level. Easy
names a fraction, Medium adds red and blue portions with the same denominator,
and Hard finds a missing numerator in a listed equivalent-fraction family.
Each round permits two attempts and one 3-coin hint. Correct first attempts
earn 3 stars; second attempts earn 1. At level completion, wallet coins equal
the stars earned during that level; the game awards no XP. A new child profile
starts with 20 shared wallet coins. Pizza wedges are drawn in-app because the
exported asset set does not include pizza artwork.

Online multiplayer is intentionally disabled. TODO: add a shared session
backend that distributes identical puzzles and resolves fair two-player
submissions before exposing a multiplayer mode.

## Slot Wars

Slot Wars is a solo, untimed Course 2 order-of-operations game. Place all the
unique digit cards into the equation slots, then SLAM. Easy uses addition and
subtraction; Medium adds multiplication and division; Hard adds parentheses,
negative results, and target challenges. Maximize/minimize puzzles compare the
answer against every valid digit arrangement, and target puzzles are generated
from a reachable arrangement. Wrong answers do not consume attempts. Correct
rounds award 8 XP and 12 coins.

## Fair Share

Fair Share is a solo, untimed Course 2 equal-sharing game with five challenges
per session. Easy distributes four digit cards into two groups, Medium
distributes nine cards into three groups, and Hard distributes twelve cards
into four groups. Cards are digits 0–9; every card must be used exactly once.
The generator guarantees a solvable distribution, while validation compares
group totals so every correct arrangement is accepted. A correct challenge
awards 8 XP and 12 coins. Difficulty is saved per child profile.

## Factor Frenzy

Factor Frenzy is a separate, solo Course 2 collection game. Easy is a 4×4,
60-second round with a target from 1–25; Medium and Hard use a 4×5 grid for 45
seconds, with targets from 25–60 and 1–100 respectively. Only digits 1–9 are
playable. Correct factors are collected and earn one coin; incorrect cards
remain. The grid refreshes every 10 seconds, with no refresh countdown shown.
Easy and Medium keep their target; Hard changes to a different target on every
refresh. Generated boards guarantee at least three factor cards, and repeated
values are kept apart orthogonally where possible. Difficulty is saved per
child profile.

## Decimal Dash

Decimal Dash is a solo, untimed Course 2 decimal game with five challenges per
session. Easy uses four distinct digit cards to build the largest, smallest, or
closest decimal (one integer and three fractional places). Closest answers are
validated by actual numerical distance. Medium rounds a decimal to the nearest
whole number or tenth; Hard converts familiar fractions to decimals using
individual digit cards. Answers use exact integer arithmetic, and each correct
challenge awards 8 XP and 12 coins. Difficulty is saved per child profile.

## Math Bingo

Math Bingo uses a six-card digit deck and separate 3×3 boards. Claim any
unclaimed board value that can be made from two or three distinct cards. Easy
uses addition, Medium multiplication, and Hard lets the player choose either.
Boards are generated only from reachable results; three in a row wins. Solo and
Player vs AI are playable without a timer. Online Player vs Player is disabled
until a shared session service can synchronize boards and claims. Human claims
award one coin.

## Ice Trail

Ice Trail is a solo Course 3 number-pattern game with five untimed trails per
session. Easy uses positive addition sequences, Medium uses signed addition
sequences that may cross zero, and Hard uses multiplication sequences including
negative values. Choose the missing stepping stone from four options. Wrong
answers do not advance the trail or cost coins; each correct answer awards 8 XP
and 12 coins. Difficulty is saved per child profile.

## Fraction Clash

Fraction Clash is an untimed Course 2 fraction game with five challenges per
session. Easy uses four digit cards to build the largest or smallest proper
fraction. Medium uses digits 0–9 to find any fraction strictly between two
bounds or multiply fractions; equivalent products are accepted. Hard asks the
player to simplify or multiply and simplify, requiring lowest terms. Medium
allows eight incorrect attempts and Hard six; Easy is unlimited. Correct
challenges award 8 XP and 12 coins.

Solo and local two-player modes are available. Local players take turns on the
same device and share each generated challenge; online play is deferred until a
shared session backend can synchronize puzzles and submissions.

## Artwork

Images in `assets/` are declared in `pubspec.yaml` and used for the splash,
welcome, journey, course backgrounds, number cards (0–9), animal avatars, and
bottom navigation. Values without exported card artwork (negative cards and
10–12) continue to use the in-app number-card fallback.
