# Which email should the retailer send?

Analysis of a real randomized test of two marketing emails on 64,000 customers, using SQL (PostgreSQL), R, and Tableau.

**The finding.** Both emails raised spending over two weeks, and the men's merchandise email raised it more than the women's. The recommendation is to send the men's email to every customer who bought within the past year, as long as it costs less than break-even. The test gives no reliable basis for sending different emails to different customers.

![Estimated effect on spend per customer, with 95% intervals. Men's email vs no email: +$0.77. Women's email vs no email: +$0.42. Men's vs women's: +$0.35.](report/effects.png)

| Comparison | Extra spend per customer | 95% interval | Adjusted p-value |
| :--- | ---: | ---: | ---: |
| Men's email vs no email | $0.77 | $0.49 to $1.05 | below 0.001 |
| Women's email vs no email | $0.42 | $0.17 to $0.68 | 0.002 |
| Men's email vs women's email | $0.35 | $0.03 to $0.66 | 0.030 |

Customers who got no email spent $0.65 on average. The gap between the two emails is the least certain result.

## Read more

- [Interactive dashboard](https://public.tableau.com/app/profile/peter.thompson3425/viz/EmailABTest/1_Result) on Tableau Public, with a break-even calculator
- [One-page recommendation](report/recommendation.pdf), written for a marketing director
- [Full report](report/report.pdf)
- [Analysis plan](analysis_plan.md), saved before any results were calculated by email group

## The question and the data

Did either email cause customers to spend more than they would have without it, and which customers should get which email?

The data comes from Kevin Hillstrom's [MineThatData E-Mail Analytics and Data Mining Challenge](https://blog.minethatdata.com/2008/03/minethatdata-e-mail-analytics-and-data.html), published March 20, 2008. A retailer randomly split 64,000 recent customers into three groups: a men's merchandise email, a women's merchandise email, or no email. It then tracked visits, purchases, and spending for two weeks.

This is an independent project using public data. The source file isn't included here. Download it from the link above.

## How it was done

1. **Planned first.** The main measure, comparisons, customer segments, and decision rules were fixed before looking at results.
2. **Checked the data and the split.** Group sizes and 18 customer characteristics were compared before any results.
3. **Measured the effects.** Spend per customer counts everyone, including those who spent nothing. Welch t-tests decide each result, adjusted for three comparisons with the Holm method. A bootstrap and a regression check them.
4. **Tested segments directly.** One test per segment type asks whether the effects differ between its groups. None passed.
5. **Calculated break-even.** The data has no margin or email cost, so the report shows the highest cost per email that would still pay, across a range of margins.

The main results and the segment results were calculated in both SQL and R, and they match.

## Limitations

- **One retailer, one campaign, 2008 or earlier.** The dollar amounts won't carry over to other companies or to today's email habits.
- **Two weeks of results.** Some purchases may only have been pulled forward.
- **No cost, margin, or unsubscribe data.** The test can't show whether either email made money.
- **Few purchases.** Only 578 of the 64,000 customers bought anything in the two weeks.
- **Merchandise and message are mixed.** The test can't say why one email did better.

The report has the full list.

## What's in this repository

| Folder | Contents |
| :--- | :--- |
| `sql/` | Numbered queries. Each starts with the question it answers. |
| `R/` | Statistical tests, checks, and break-even |
| `data/processed/` | Saved results, which the report reads |
| `report/` | The report and recommendation, in Quarto |
| `dashboard/` | Tableau workbook and the files it reads |

The source is one flat file. The SQL splits it by design into three related tables, as a company would store them: `customers`, `email_assignments`, and `outcomes`.

## Run it yourself

You need PostgreSQL, R, and [Quarto](https://quarto.org) 1.4 or later, which can make the PDFs without LaTeX.

1. Create a database named `email_ab_test` and run `sql/01_create_staging.sql`.
2. Import the CSV into `staging_email_test`, leaving out the `customer_id` column, which fills itself in.
3. Run `sql/02` to `sql/11` in order. `sql/03` checks the load.
4. In R, install the packages:
   ```r
   install.packages(c("DBI", "RPostgres", "nnet", "sandwich", "ggplot2", "knitr", "rmarkdown"))
   ```
5. Add your database password to `.Renviron` as `EMAIL_AB_PASSWORD=your_password`, then restart R. Never put it in the code.
6. From the project folder, run `R/01` to `R/07` in order.
7. Render the report:
   ```
   quarto render report/report.qmd
   quarto render report/recommendation.qmd
   ```

## Author

Peter Thompson ([portfolio](https://www.datascienceportfol.io/pct29))
