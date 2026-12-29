///|
/// PrizeRadar: score AI competitions by expected value, not headline prize.
/// All money values are in yuan; probabilities are whole percents (0-100).

///|
/// Expected prize money per hour of work, in yuan.
/// Example: a 500 yuan completion prize at 80% success over 8 hours
/// gives 500 * 80 / 100 / 8 = 50 yuan per hour.
pub fn expected_per_hour(
  prize_yuan : Int32,
  win_prob_percent : Int32,
  hours : Int32,
) -> Int32 {
  if hours <= 0 || prize_yuan <= 0 || win_prob_percent <= 0 {
    0
  } else {
    prize_yuan * win_prob_percent / 100 / hours
  }
}

///|
/// Total score from 0 to 100.
/// - Expected value per hour: up to 50 points
/// - Days left before deadline: up to 20 points
/// - Fully online (no in-person attendance): 15 points
/// - Solo entry allowed: 15 points
pub fn score(
  prize_yuan : Int32,
  win_prob_percent : Int32,
  hours : Int32,
  days_left : Int32,
  online : Bool,
  solo : Bool,
) -> Int32 {
  let ev = expected_per_hour(prize_yuan, win_prob_percent, hours)
  let ev_points = if ev >= 200 {
    50
  } else if ev >= 100 {
    40
  } else if ev >= 50 {
    30
  } else if ev >= 20 {
    20
  } else if ev >= 5 {
    10
  } else {
    0
  }
  let time_points = if days_left >= 14 {
    20
  } else if days_left >= 7 {
    15
  } else if days_left >= 3 {
    8
  } else {
    0
  }
  let online_points = if online { 15 } else { 0 }
  let solo_points = if solo { 15 } else { 0 }
  ev_points + time_points + online_points + solo_points
}

///|
/// Letter grade for a score: S / A / B / C.
pub fn grade(total : Int32) -> String {
  if total >= 85 {
    "S"
  } else if total >= 70 {
    "A"
  } else if total >= 50 {
    "B"
  } else {
    "C"
  }
}

///|
/// One-line verdict for a competition.
pub fn verdict(
  prize_yuan : Int32,
  win_prob_percent : Int32,
  hours : Int32,
  days_left : Int32,
  online : Bool,
  solo : Bool,
) -> String {
  let total = score(
    prize_yuan, win_prob_percent, hours, days_left, online, solo,
  )
  let ev = expected_per_hour(prize_yuan, win_prob_percent, hours)
  "score=\{total} grade=\{grade(total)} expected=\{ev} yuan/hour"
}
