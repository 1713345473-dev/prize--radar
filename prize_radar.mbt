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

///|
/// One competition entry, as imported from a CSV list.
#derive(Debug)
pub(all) struct Competition {
  name : String
  prize_yuan : Int32
  win_prob_percent : Int32
  hours : Int32
  days_left : Int32
  online : Bool
  solo : Bool
}

///|
/// Expected prize money per hour for this competition.
pub fn Competition::expected_per_hour(self : Competition) -> Int32 {
  expected_per_hour(self.prize_yuan, self.win_prob_percent, self.hours)
}

///|
/// Total 0-100 score for this competition.
pub fn Competition::score(self : Competition) -> Int32 {
  score(
    self.prize_yuan,
    self.win_prob_percent,
    self.hours,
    self.days_left,
    self.online,
    self.solo,
  )
}

///|
/// Parse a non-negative integer; None on any invalid character.
fn parse_nonneg_int(text : StringView) -> Int32? {
  let trimmed = text.trim()
  if trimmed.is_empty() {
    return None
  }
  let mut value = 0
  for ch in trimmed {
    if ch < '0' || ch > '9' {
      return None
    }
    value = value * 10 + (ch.to_int() - '0'.to_int())
  }
  Some(value)
}

///|
/// Parse a "1"/"0" flag; None otherwise.
fn parse_flag(text : StringView) -> Bool? {
  match text.trim().to_owned() {
    "1" => Some(true)
    "0" => Some(false)
    _ => None
  }
}

///|
/// Import competitions from CSV text.
///
/// Format (header required, one competition per line):
///   name,prize,prob,hours,days,online,solo
///   MoonBit completion prize,500,80,8,20,1,1
///
/// - prize: yuan; prob: win probability percent (0-100)
/// - hours: estimated work hours; days: days left before deadline
/// - online / solo: 1 = yes, 0 = no
/// The header line, blank lines and malformed lines are skipped.
pub fn parse_csv(content : String) -> Array[Competition] {
  let result : Array[Competition] = []
  for raw_line in content.split("\n") {
    let line = raw_line.trim()
    if line.is_empty() || line.has_prefix("name,") {
      continue
    }
    let fields : Array[StringView] = []
    fields.push_iter(line.split(","))
    if fields.length() != 7 {
      continue
    }
    let name = fields[0].trim().to_owned()
    let prize = parse_nonneg_int(fields[1])
    let prob = parse_nonneg_int(fields[2])
    let hours = parse_nonneg_int(fields[3])
    let days = parse_nonneg_int(fields[4])
    let online = parse_flag(fields[5])
    let solo = parse_flag(fields[6])
    match (prize, prob, hours, days, online, solo) {
      (Some(p), Some(pr), Some(h), Some(d), Some(on), Some(so)) =>
        if !name.is_empty() {
          result.push({
            name,
            prize_yuan: p,
            win_prob_percent: pr,
            hours: h,
            days_left: d,
            online: on,
            solo: so,
          })
        }
      _ => ()
    }
  }
  result
}

///|
/// Rank competitions by score descending; ties broken by
/// expected yuan per hour descending. The input array is not mutated.
pub fn rank(comps : Array[Competition]) -> Array[Competition] {
  let ranked = comps.copy()
  ranked.sort_by(fn(a, b) {
    let by_score = b.score() - a.score()
    if by_score != 0 {
      by_score
    } else {
      b.expected_per_hour() - a.expected_per_hour()
    }
  })
  ranked
}

///|
/// Markdown ranking report. Competitions with at most 3 days left
/// are flagged with a deadline warning.
pub fn report(comps : Array[Competition]) -> String {
  let ranked = rank(comps)
  let mut out = "| Rank | Competition | Score | Grade | Expected yuan/hour | Days left |\n"
  out += "| --- | --- | --- | --- | --- | --- |\n"
  for i, comp in ranked {
    let total = comp.score()
    let warning = if comp.days_left <= 3 { " ⚠ 临近截止" } else { "" }
    out += "| \{i + 1} | \{comp.name} | \{total} | \{grade(total)} | " +
      "\{comp.expected_per_hour()} | \{comp.days_left}\{warning} |\n"
  }
  out
}
