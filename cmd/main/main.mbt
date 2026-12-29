///|
fn main {
  println("PrizeRadar - pick the easiest prize first")
  println(
    "MoonBit completion prize 500 yuan: " +
    @lib.verdict(500, 80, 8, 20, true, true),
  )
  println(
    "Yichun AIGC poster prize 1500 yuan: " +
    @lib.verdict(1500, 10, 6, 5, true, true),
  )
  println(
    "Headline 100000 yuan prize: " +
    @lib.verdict(100000, 1, 60, 10, true, false),
  )
}
