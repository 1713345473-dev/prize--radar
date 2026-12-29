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
