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

///|
/// Days since civil epoch (Howard Hinnant's algorithm), for a
/// proleptic Gregorian date. Only differences between two results
/// are meaningful here.
fn days_from_civil(year : Int32, month : Int32, day : Int32) -> Int32 {
  let y = if month <= 2 { year - 1 } else { year }
  let era = (if y >= 0 { y } else { y - 399 }) / 400
  let yoe = y - era * 400
  let mp = if month > 2 { month - 3 } else { month + 9 }
  let doy = (153 * mp + 2) / 5 + day - 1
  let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
  era * 146097 + doe
}

///|
/// Whether a year is a Gregorian leap year.
fn is_leap_year(year : Int32) -> Bool {
  year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

///|
/// Parse a "YYYY-MM-DD" date into a day count; None if the text is
/// not a valid calendar date (month/day ranges and leap years are
/// checked, so 2027-02-29 is rejected but 2028-02-29 is accepted).
fn parse_date(text : StringView) -> Int32? {
  let parts : Array[StringView] = []
  parts.push_iter(text.trim().split("-"))
  if parts.length() != 3 {
    return None
  }
  match
    (
      parse_nonneg_int(parts[0]),
      parse_nonneg_int(parts[1]),
      parse_nonneg_int(parts[2]),
    ) {
    (Some(year), Some(month), Some(day)) => {
      if year < 1970 || month < 1 || month > 12 || day < 1 {
        return None
      }
      let month_days = match month {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31
        4 | 6 | 9 | 11 => 30
        _ => if is_leap_year(year) { 29 } else { 28 }
      }
      if day > month_days {
        None
      } else {
        Some(days_from_civil(year, month, day))
      }
    }
    _ => None
  }
}

///|
/// Days from `today` until `deadline`, both "YYYY-MM-DD".
/// Negative when the deadline has already passed; None when either
/// date is invalid. Example: 2026-12-30 to 2027-01-03 is 4 days.
pub fn days_until(today : String, deadline : String) -> Int32? {
  match (parse_date(today[:]), parse_date(deadline[:])) {
    (Some(from), Some(to)) => Some(to - from)
    _ => None
  }
}

///|
/// Import competitions from CSV text whose fifth column is a
/// deadline date instead of a day count:
///
///   name,prize,prob,hours,deadline,online,solo
///   Yichun AIGC poster prize,1500,10,6,2027-01-03,1,1
///
/// `today` is "YYYY-MM-DD"; days_left is computed from it and
/// clamped at 0 for deadlines that have already passed. The header
/// line, blank lines and malformed lines are skipped, as in
/// `parse_csv`. An invalid `today` yields an empty list.
pub fn parse_csv_with_deadlines(
  content : String,
  today : String,
) -> Array[Competition] {
  let result : Array[Competition] = []
  let today_days = parse_date(today[:])
  if today_days is None {
    return result
  }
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
    let deadline = parse_date(fields[4])
    let online = parse_flag(fields[5])
    let solo = parse_flag(fields[6])
    match (prize, prob, hours, deadline, online, solo, today_days) {
      (Some(p), Some(pr), Some(h), Some(dl), Some(on), Some(so), Some(td)) =>
        if !name.is_empty() {
          let left = dl - td
          result.push({
            name,
            prize_yuan: p,
            win_prob_percent: pr,
            hours: h,
            days_left: if left < 0 {
              0
            } else {
              left
            },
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
/// Configurable scoring weights. The four components are scaled
/// proportionally from the default model (ev 50 / time 20 /
/// online 15 / solo 15), so any non-negative weights work; keep
/// them summing to 100 if you want scores to stay on a 0-100 scale.
/// Example: someone who can only enter online solo events might
/// raise `online` and `solo` and lower `ev`.
#derive(Debug)
pub(all) struct Weights {
  ev : Int32
  time : Int32
  online : Int32
  solo : Int32
}

///|
/// The default weights used by `score`, `rank` and `report`.
pub fn default_weights() -> Weights {
  { ev: 50, time: 20, online: 15, solo: 15, }
}

///|
/// Score this competition under custom weights. With
/// `default_weights()` the result equals `score()`.
pub fn Competition::score_with(self : Competition, weights : Weights) -> Int32 {
  let ev = self.expected_per_hour()
  let ev_raw = if ev >= 200 {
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
  let time_raw = if self.days_left >= 14 {
    20
  } else if self.days_left >= 7 {
    15
  } else if self.days_left >= 3 {
    8
  } else {
    0
  }
  ev_raw * weights.ev / 50 +
  time_raw * weights.time / 20 +
  (if self.online { weights.online } else { 0 }) +
  (if self.solo { weights.solo } else { 0 })
}

///|
/// Rank competitions under custom weights; ties broken by expected
/// yuan per hour descending. The input array is not mutated.
pub fn rank_with(
  comps : Array[Competition],
  weights : Weights,
) -> Array[Competition] {
  let ranked = comps.copy()
  ranked.sort_by(fn(a, b) {
    let by_score = b.score_with(weights) - a.score_with(weights)
    if by_score != 0 {
      by_score
    } else {
      b.expected_per_hour() - a.expected_per_hour()
    }
  })
  ranked
}

///|
/// Markdown ranking report under custom weights, same layout and
/// deadline warning as `report`.
pub fn report_with(comps : Array[Competition], weights : Weights) -> String {
  let ranked = rank_with(comps, weights)
  let mut out = "| Rank | Competition | Score | Grade | Expected yuan/hour | Days left |\n"
  out += "| --- | --- | --- | --- | --- | --- |\n"
  for i, comp in ranked {
    let total = comp.score_with(weights)
    let warning = if comp.days_left <= 3 { " ⚠ 临近截止" } else { "" }
    out += "| \{i + 1} | \{comp.name} | \{total} | \{grade(total)} | " +
      "\{comp.expected_per_hour()} | \{comp.days_left}\{warning} |\n"
  }
  out
}
