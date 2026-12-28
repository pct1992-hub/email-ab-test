# Analysis plan: email A/B test

- **Drafted:** 2026-12-27

This plan was written before calculating any visits, conversions, or spend by email group. Its purpose is to fix the rules first, so the results can't influence them.

## 1. The question

Did either email cause customers to spend more than they would have without it, and which customers should get which email?

**The test.** 64,000 customers who had bought within the past twelve months were randomly split into thirds: a men's merchandise email, a women's merchandise email, or no email. Results were tracked for two weeks. Source: Kevin Hillstrom, [MineThatData E-Mail Analytics and Data Mining Challenge](https://blog.minethatdata.com/2008/03/minethatdata-e-mail-analytics-and-data.html), March 20, 2008.

**What we are estimating.** The effect of *sending* an email. Every customer counts in the group they were assigned to. The file doesn't say who opened the email, so we can't measure the effect of reading it.

## 2. Measures

| Role | Measure | Definition |
| :--- | :--- | :--- |
| **Main** | Spend per customer | Total two-week spend divided by all customers in the group, including those who spent nothing |
| Supporting evidence | Visit rate | Share of all customers in the group who visited the website |
| Supporting evidence | Conversion rate | Share of all customers in the group who bought |

**Why spend per customer.** It is closest to the business decision, and it keeps the comparison fair. Average spend among buyers only would compare different kinds of people, because the email may change who buys.

**Rules**

- Visits and conversions are supporting evidence. They can't replace spend as the main measure, whatever they show. If spend is inconclusive and visits are clearly up, the headline is still "inconclusive on spend."
- Spend is revenue, not profit. A rise in spend does not show that a campaign paid for itself. The break-even analysis covers that.

## 3. The three comparisons

1. Men's email against no email
2. Women's email against no email
3. Men's email against women's email

Each result is the difference in average spend per customer. All tests are two-sided, so an email that lowers spending would also be detected.

Comparison 3 is needed to say that one email beat the other. If one email clears the bar against no email and the other doesn't, that alone does not show a difference between them.

## 4. Confidence level, multiple tests, and method

**Confidence level:** 95%, which means a 5% significance level.

**Adjusting for multiple tests.** Three tests give three chances of a false alarm. The Holm method keeps the chance of any false alarm across the three at 5%. It ranks the p-values and holds the smallest one to the strictest standard (0.05 / 3), the next to 0.05 / 2, and the last to 0.05. It is never less powerful than the simpler Bonferroni method.

- The three spend comparisons form one family. They alone decide the headline.
- Visits and conversions each get their own Holm adjustment across the same three comparisons, and are reported as supporting evidence.

**The deciding rule.** The Holm-adjusted p-value from the Welch t-test decides each comparison. "Clear" in this plan means that p-value is below 0.05.

**Reading the 95% intervals.** Each result will show the Welch 95% interval next to the adjusted p-value. The interval shows the range of effects that fit the data. It covers one comparison at a time and is not adjusted for having three, so the two can seem to disagree:

| 95% interval | Adjusted p-value | How to read it |
| :--- | :--- | :--- |
| Excludes zero | Below 0.05 | Clear result. |
| Includes zero | 0.05 or above | Inconclusive. |
| Excludes zero | 0.05 or above | The seeming disagreement. The comparison would pass on its own but not after allowing for three tests. The adjusted p-value decides, so the result is inconclusive. We may describe it as suggestive and worth retesting. |
| Includes zero | Below 0.05 | Can't happen here, because Holm only raises p-values. If it appears, there is a calculation error to find. |

**One deciding test.** Several methods will be run, so the one that counts is chosen now:

| Method | Role |
| :--- | :--- |
| Welch t-test on the raw difference in average spend | **Decides the result**, after the Holm adjustment |
| Bootstrap, 10,000 resamples within each group, percentile interval, seed 20261227 | Checks the Welch interval, because most customers spend nothing and a few spend a lot |
| Regression on email group plus recency, past-year spend, men's and women's purchase flags, zip code type, new-customer flag, and channel, with robust standard errors | Checks whether adjusting for information known before the email changes the answer |
| Spend capped at the 99th percentile of buyers' spend, all groups combined | Checks whether a few very large orders drive the answer |

The Welch and bootstrap 95% intervals will be shown side by side. We will say that the bootstrap differs if only one of the two intervals includes zero, or if either end moves by more than 10% of the Welch interval's width.

If any check differs from the Welch test about whether an effect exists, the Welch result still decides, but we will report the disagreement and call the result fragile. We will not switch to the more favorable method.

Visit and conversion rates will use two-proportion z-tests, with 95% intervals for the difference.

## 5. Customer segments

Four segment types, all based on information known before the email. The cut points are set here and don't depend on results.

| # | Segment type | Groups | Reason |
| :--- | :--- | :--- | :--- |
| 1 | Past merchandise | Men's only, women's only, both (and neither, if any exist) | The emails differ by merchandise, so the match with past purchases is the most direct reason for customers to respond differently. It is also the easiest to act on. |
| 2 | Recency | Last purchase 6 months ago or less, more than 6 months | Recent buyers may purchase without a reminder. Customers who have been away longer may gain more from one, or may have lost interest. |
| 3 | Past-year spend | Three roughly equal groups, using cut points from all 64,000 customers | Heavier spenders may have more to spend, or may already be buying as much as they want. |
| 4 | New or existing | New in the past twelve months, existing | Existing customers know the store and its emails. New customers have less of a habit, so an email may affect them differently. |

**Left out on purpose:** channel and zip code type. They have plausible stories but less direct ones, and every added segment type makes the adjustment stricter for the rest. Any look at them will be labeled exploratory.

**How segments will be judged**

1. For each segment type, one test on spend asks whether the email effects differ between its groups. This is a joint test of the email-by-segment terms in a regression with robust standard errors.
2. Holm adjusts across the four tests.
3. If a segment type passes, we compare the emails within each of its groups, with Holm applied across those comparisons, and may recommend targeting on it.
4. If it doesn't pass, we recommend the same treatment for everyone on that dimension. We won't point to one group being significant while another is not, because that is not evidence that they differ.

Segment effects will be shown with intervals and sample sizes in either case. The four types overlap (for example, new customers may have lower past-year spend), so they are four views of the same customers, not four separate findings.

## 6. The smallest effect the test can reliably detect

"Reliably" means an 80% chance of detecting a real effect of that size.

**Method.** Take the standard deviation of spend across all 64,000 customers combined, without splitting or showing anything by email group. That is **$15.04**. Then multiply it by the figures below, which assume about 21,333 customers per group. This was calculated on 2026-12-27 from the spend column alone, and no results by email group were calculated.

| Situation | Smallest detectable difference, in standard deviations of spend | In dollars per customer |
| :--- | :--- | :--- |
| One comparison at the 5% level | 0.027 | $0.41 |
| Holm's strictest step (0.05 / 3) | 0.031 | **$0.47** |

The second row is the cautious figure to quote.

- **A smaller real effect could easily be missed.** That is why an unclear result is called inconclusive.
- **This is a planning figure, not a pass mark.** The deciding rule in section 4 judges the result. An observed difference below this size can still be clear, and the figure won't be used to explain away a result afterward.
- **Segments are harder.** For a segment type split into two equal halves, the difference *between* the two effects must be about twice as large to be detected, or about $0.82 for one comparison at the 5% level. Uneven splits and the Holm adjustment raise that further. Segment findings on spend may well be inconclusive, and we will say so if they are.

## 7. Checks before looking at results

1. **Data quality:** row count is 64,000; missing values; allowed values; spend without a conversion; conversion without a visit. The source defines a visit as a website visit but doesn't say whether purchases were limited to the website. A conversion without a visit would therefore be reported and investigated, not assumed to be an error.
2. **Group sizes:** chi-square test against an even three-way split. A p-value below 0.01 means stop and investigate.
3. **Balance:** compare the groups on every characteristic known before the email. Chance alone gives standardized differences of about 0.01 at this sample size, so anything above 0.03 gets investigated. The common 0.1 cutoff is too loose here. One joint test asks whether these characteristics predict email group, with the same 0.01 threshold.
4. **If a check fails:** we don't claim that an email caused anything until the failure is explained.

**Rows.** The file has no customer ID, so we add a row number. Two identical rows may be two similar customers, so we count and report them but keep them. No customers will be removed for spending a lot or for spending nothing.

## 8. Decision rules for spend per customer

**Inconclusive means the test couldn't settle the question. It does not mean the email had no effect.** For any inconclusive result, we will report the 95% interval, so readers can see which effects are still possible.

**Step 1. Each email against no email**

| Result | What we say |
| :--- | :--- |
| Clear, email higher | The email raised spending per customer over two weeks. |
| Clear, email lower | The email lowered spending per customer over two weeks. |
| Inconclusive | The test couldn't settle whether the email changed spending. |

**Step 2. Men's email against women's email**

| Result | What we say |
| :--- | :--- |
| Clear | The email with higher spend did better than the other. |
| Inconclusive | The test couldn't settle which email did better. |

**Step 3. What we recommend**

| Against no email | Recommendation |
| :--- | :--- |
| Both higher | If step 2 is clear, prefer the email with higher spend. If not, either is supported, and the choice rests on cost and strategy. |
| One higher, the other inconclusive | Send the one that was higher. Only call it better than the other email if step 2 is clear. |
| One higher, one lower | Send the one that was higher. Don't send the other. |
| Both inconclusive | No recommendation to send either on spending grounds. Suggest a larger follow-up test. If step 2 is clear, test the email with higher spend first. |
| One lower, the other inconclusive | Don't send the one that was lower. Suggest a follow-up test of the other. |
| Both lower | Send neither. |

Every "send" recommendation depends on break-even. A targeting recommendation also has to pass the segment rules in section 5. If a result is fragile under section 4, the recommendation will say so.

**Break-even.** The data has no margin or email cost, and we won't invent them. We will report the highest cost per email at which each campaign still pays, across a range of margins, using both the estimated effect and the lower end of its 95% interval.

## 9. Limits of this plan

- **The results have been public since 2008.** This plan can't prove that nobody had seen them. Some published results for this dataset were already known when the plan was drafted. None were used to make these choices, and each one has a stated reason so readers can judge it for themselves.
- **One retailer, one campaign, two weeks.** Some purchases may only have been pulled forward.
- **Recent customers only.** Nothing here applies to people who hadn't bought within the past year.
- **Merchandise and message are mixed.** The test can't say why one email did better.
- **Unknowns.** The source doesn't cover unsubscribes, or whether customers received other marketing during the test.

## 10. Changes after approval

Any change will be added here with its date and reason, and with a note on whether results had been seen. Analyses not in this plan will be labeled exploratory.

| Date | Change | Reason | Results seen? |
| :--- | :--- | :--- | :--- |
| 2026-12-27 | Section 9: reworded the note about prior knowledge of published results | Wording only, at the author's preference. The measures, tests, segments, and decision rules are unchanged. | Yes |
