///|
test "expected_per_hour" {
  assert_eq(@prize_radar.expected_per_hour(500, 80, 8), 50)
  assert_eq(@prize_radar.expected_per_hour(6000, 5, 20), 15)
  assert_eq(@prize_radar.expected_per_hour(500, 80, 0), 0)
}

///|
test "score prefers online solo completion prizes" {
  // MoonBit-style completion prize: 500 yuan, 80%, 8h, 20 days, online, solo
  assert_eq(@prize_radar.score(500, 80, 8, 20, true, true), 80)
  // Headline prize, tiny win chance, rushed, offline, team-only
  assert_eq(@prize_radar.score(100000, 1, 60, 2, false, false), 10)
}

///|
test "grade" {
  assert_eq(@prize_radar.grade(90), "S")
  assert_eq(@prize_radar.grade(80), "A")
  assert_eq(@prize_radar.grade(55), "B")
  assert_eq(@prize_radar.grade(20), "C")
}

///|
test "parse_csv imports rows and skips malformed lines" {
  let csv =
    #|name,prize,prob,hours,days,online,solo
    #|MoonBit completion prize,500,80,8,20,1,1
    #|
    #|Broken row,not-a-number,10,6,5,1,1
    #|Too few fields,1500,10
    #|Bad flag,1500,10,6,5,yes,1
    #|Yichun AIGC poster prize,1500,10,6,5,1,1
    #|
  let comps = @prize_radar.parse_csv(csv)
  assert_eq(comps.length(), 2)
  assert_eq(comps[0].name, "MoonBit completion prize")
  assert_eq(comps[0].prize_yuan, 500)
  assert_eq(comps[0].online, true)
  assert_eq(comps[1].name, "Yichun AIGC poster prize")
  assert_eq(comps[1].days_left, 5)
}

///|
test "rank sorts by score then expected per hour" {
  let csv =
    #|name,prize,prob,hours,days,online,solo
    #|Headline global hackathon,100000,1,60,10,1,0
    #|MoonBit completion prize,500,80,8,20,1,1
    #|Tianchi Zhihu table challenge,6000,5,20,2,1,1
    #|
  let ranked = @prize_radar.rank(@prize_radar.parse_csv(csv))
  assert_eq(ranked[0].name, "MoonBit completion prize")
  // Both score 40; the headline prize wins the tie on expected yuan/hour.
  assert_eq(ranked[1].name, "Headline global hackathon")
  assert_eq(ranked[2].name, "Tianchi Zhihu table challenge")
}

///|
test "report flags deadlines within 3 days" {
  let csv =
    #|name,prize,prob,hours,days,online,solo
    #|MoonBit completion prize,500,80,8,20,1,1
    #|Tianchi Zhihu table challenge,6000,5,20,2,1,1
    #|
  let text = @prize_radar.report(@prize_radar.parse_csv(csv))
  assert_true(
    text.contains("| 1 | MoonBit completion prize | 80 | A | 50 | 20 |"),
  )
  assert_true(text.contains("⚠ 临近截止"))
}

///|
test "days_until computes calendar distance" {
  assert_eq(@prize_radar.days_until("2026-12-30", "2027-01-03"), Some(4))
  assert_eq(@prize_radar.days_until("2026-12-30", "2026-12-30"), Some(0))
  assert_eq(@prize_radar.days_until("2027-01-03", "2026-12-30"), Some(-4))
  // Leap year: 2028 has a Feb 29, 2027 does not.
  assert_eq(@prize_radar.days_until("2028-02-28", "2028-03-01"), Some(2))
  assert_eq(@prize_radar.days_until("2027-02-28", "2027-03-01"), Some(1))
  assert_eq(@prize_radar.days_until("2027-02-29", "2027-03-01"), None)
  assert_eq(@prize_radar.days_until("not-a-date", "2027-01-03"), None)
  assert_eq(@prize_radar.days_until("2026-12-30", "2027-13-01"), None)
}

///|
test "parse_csv_with_deadlines derives days_left from dates" {
  let csv =
    #|name,prize,prob,hours,deadline,online,solo
    #|Yichun AIGC poster prize,1500,10,6,2027-01-03,1,1
    #|Already closed,500,80,8,2026-12-01,1,1
    #|Bad date,500,80,8,2027-02-29,1,1
    #|
  let comps = @prize_radar.parse_csv_with_deadlines(csv, "2026-12-30")
  assert_eq(comps.length(), 2)
  assert_eq(comps[0].days_left, 4)
  // Past deadlines clamp to 0 instead of going negative.
  assert_eq(comps[1].days_left, 0)
  assert_eq(@prize_radar.parse_csv_with_deadlines(csv, "garbage").length(), 0)
}

///|
test "custom weights rescale the score" {
  let csv =
    #|name,prize,prob,hours,days,online,solo
    #|MoonBit completion prize,500,80,8,20,1,1
    #|Offline team hackathon,20000,10,40,20,0,0
    #|
  let comps = @prize_radar.parse_csv(csv)
  // Default weights reproduce the plain score.
  assert_eq(
    comps[0].score_with(@prize_radar.default_weights()),
    comps[0].score(),
  )
  // Online/solo-heavy weights: the offline team event loses all
  // access points and falls further behind.
  let access_first : @prize_radar.Weights = {
    ev: 30,
    time: 10,
    online: 30,
    solo: 30,
  }
  assert_eq(comps[0].score_with(access_first), 88)
  assert_eq(comps[1].score_with(access_first), 28)
  let ranked = @prize_radar.rank_with(comps, access_first)
  assert_eq(ranked[0].name, "MoonBit completion prize")
  assert_true(
    @prize_radar.report_with(comps, access_first).contains("| 88 | S |"),
  )
}
