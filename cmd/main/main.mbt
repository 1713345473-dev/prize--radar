///|
/// Demo: import a CSV competition list and print the ranking report.
/// The same data lives in examples/competitions.csv.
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
}
