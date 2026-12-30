///|
/// Demo: import a CSV competition list and print the ranking report.
/// The same data lives in examples/competitions.csv; the deadline
/// variant is in examples/competitions-deadlines.csv.
fn main {
  let csv =
    #|name,prize,prob,hours,days,online,solo
    #|MoonBit completion prize,500,80,8,20,1,1
    #|Yichun AIGC poster prize,1500,10,6,5,1,1
    #|Tianchi Zhihu table challenge,6000,5,20,2,1,1
    #|Build on SGLang hackathon,8000,10,30,16,1,0
    #|Baidu AI creation league,10000,5,40,27,1,1
    #|Guangyuyuan AI short video prize,8000,8,15,60,1,1
    #|Headline global hackathon,100000,1,60,10,1,0
    #|
  let comps = @lib.parse_csv(csv)
  println("PrizeRadar - pick the easiest prize first")
  println("Imported \{comps.length()} competitions, ranked by expected value:")
  println("")
  println(@lib.report(comps))

  // v3: deadline dates instead of hand-counted days. `today` is
  // passed in explicitly so results are reproducible in tests.
  let deadline_csv =
    #|name,prize,prob,hours,deadline,online,solo
    #|Yichun AIGC video prize,5000,8,25,2027-01-03,1,1
    #|Guangyuyuan AI short video prize,8000,8,15,2027-03-01,1,1
    #|
  let dated = @lib.parse_csv_with_deadlines(deadline_csv, "2026-12-30")
  println("With deadline dates (today = 2026-12-30):")
  println("")
  println(@lib.report(dated))

  // v3: custom weights for someone who can only enter online,
  // solo events - access matters more than headline expected value.
  let access_first : @lib.Weights = { ev: 30, time: 10, online: 30, solo: 30, }
  println("Same list, online/solo-first weights (ev30/time10/online30/solo30):")
  println("")
  println(@lib.report_with(comps, access_first))
}
