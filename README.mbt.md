# PrizeRadar · AI 比赛奖金期望值评分器

用 MoonBit 写的开源小工具：不看奖金头条，看**期望值**。
帮独立开发者在众多 AI / AIGC 比赛里，先挑最简单、最容易拿奖、不用真人到场的那一场。

## 评分模型（满分 100）

- 期望时薪 = 奖金 × 获奖概率 ÷ 工时，最高 50 分
- 截止剩余天数，最高 20 分
- 全程线上、无需到场，15 分
- 可个人参赛，15 分

等级：S ≥ 85，A ≥ 70，B ≥ 50，其余 C。

## v2：导入比赛清单，自动排名

把收集到的比赛写成 CSV，一次导入、批量评分、生成 Markdown 排名报告，
3 天内截止的比赛会标注 ⚠ 临近截止。

CSV 格式（表头固定，online / solo 用 1 表示是、0 表示否）：

```csv
name,prize,prob,hours,days,online,solo
MoonBit completion prize,500,80,8,20,1,1
Yichun AIGC poster prize,1500,10,6,5,1,1
```

- `prize` 奖金（元），`prob` 获奖概率（百分比），`hours` 预计工时
- `days` 距截止天数，`online` 是否全程线上，`solo` 是否可个人参赛
- 空行与格式错误的行会被自动跳过

库 API：`parse_csv` 解析清单，`rank` 按分数降序排序（同分按期望时薪），
`report` 生成排名表。完整示例数据见 `examples/competitions.csv`。

## 运行

```bash
moon run cmd/main
moon test
```

实际输出：

```text
PrizeRadar - pick the easiest prize first
Imported 7 competitions, ranked by expected value:

| Rank | Competition | Score | Grade | Expected yuan/hour | Days left |
| --- | --- | --- | --- | --- | --- |
| 1 | MoonBit completion prize | 80 | A | 50 | 20 |
| 2 | Guangyuyuan AI short video prize | 70 | A | 42 | 60 |
| 3 | Baidu AI creation league | 60 | B | 12 | 27 |
| 4 | Yichun AIGC poster prize | 58 | B | 25 | 5 |
| 5 | Build on SGLang hackathon | 55 | B | 26 | 16 |
| 6 | Headline global hackathon | 40 | C | 16 | 10 |
| 7 | Tianchi Zhihu table challenge | 40 | C | 15 | 2 ⚠ 临近截止 |
```

完成奖型比赛（500 元、高胜率）排在 10 万头条大奖之前——
这正是期望值排序想说明的事：先打最容易拿到的钱。

## 说明

- 概率与工时是使用者自己的估计，本工具只做算术与排序，不承诺任何奖金。
- 比赛信息以各赛事官网为准；参赛请遵守赛事关于 AI 使用、原创与版权的规则。
- AI 辅助开发：目标、评分模型与质量由参赛者掌握并可解释。

## License

Apache-2.0
