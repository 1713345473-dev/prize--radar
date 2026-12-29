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
