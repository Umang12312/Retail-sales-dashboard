# Business Insights — Retail Sales Analytics Dashboard

All figures below are calculated directly from the project dataset (`Dataset/superstore_sales_clean.csv`,
2021–2024, 5,000 orders / 10,596 order lines / 655 customers / 54 products). Each insight is paired with
the recommended business action a Data Analyst would present to stakeholders.

## Regional Performance

1. **The West region contributes ~27% of total revenue**, the highest of the four regions, while
   Central, East, and South are tightly clustered around 24% each — performance is reasonably balanced
   geographically, with West showing room to be treated as the benchmark for the other regions' playbooks.
2. **No region is in negative profit territory**, but the gap between the West's profit and Central's
   is the widest — worth investigating whether it's driven by product mix, discounting discipline, or
   customer segment mix in Central.
3. Regional sales are fairly evenly split, which suggests the company has **diversified geographic
   risk** rather than over-relying on a single market.

## Category & Sub-Category Performance

4. **Furniture carries the highest profit margin at 30.6%**, ahead of Office Supplies (24.4%) and
   Technology (24.3%) — despite Office Supplies generating the most total revenue ($14.1M).
5. **Office Supplies is the revenue leader** ($14.1M, ~47% of total sales) but its margin trails
   Furniture by over 6 points — a high-volume, lower-margin category that depends on operational
   efficiency to stay profitable.
6. **Technology has the lowest category margin (24.3%)** of the three, despite typically carrying
   premium price points — likely driven by competitive discounting on electronics-style items.
7. At the sub-category level, **Furnishings (36.7%) and Bookcases (36.1%) are the most profitable**
   sub-categories in the entire catalog — strong candidates for expanded marketing investment.
8. **Labels (11.2% margin) and Envelopes (15.1% margin) are the least profitable sub-categories** —
   commodity-like items where the company is likely competing primarily on price.
9. Desk Lamp, Binder Clips, and Notebook are the **top 3 products by total sales**, all from
   high-velocity, low-unit-price categories — confirming that revenue here is volume-driven, not
   premium-driven.

## Discounting & Profitability

10. **Discounting has a clear, severe impact on profitability**: margin steps down from 34.2% at 0%
    discount to just 7.1% at 21-30% discount.
11. **Orders discounted above 30% are actually unprofitable as a group**, posting a **-15.4% profit
    margin** — these deals are losing the company money outright, not just eating into margin.
12. Orders with **no discount at all generate the strongest margin (34.2%)** and still represent the
    largest single share of sales ($14.6M) — proof that the company doesn't need heavy discounting to
    drive volume.
13. **Recommendation**: cap discretionary discounts at 20% as a hard policy threshold; anything beyond
    that should require management approval, since the data shows margin essentially evaporates past
    that point.

## Customer Behavior

14. **The top 20% of customers (131 of 655) generate 47% of total revenue** — a meaningful but not
    extreme concentration; this is a healthier distribution than a classic "20% drives 80%" Pareto
    pattern, suggesting revenue isn't dangerously dependent on a tiny handful of accounts.
15. **89.6% of customers are repeat buyers** (more than one order), an unusually strong retention
    signal — the loyalty program / relationship-based selling model appears to be working.
16. Only **~10% of customers are one-time buyers**, representing the company's biggest growth lever:
    converting even a fraction of these into repeat customers would meaningfully lift revenue without
    new customer acquisition spend.
17. **Average Order Value is consistent across customer segments** (Consumer $5,879, Corporate $5,857,
    Home Office $6,099) — no segment is dramatically underspending, so segment-specific upsell
    campaigns should focus on order *frequency* rather than order *size*.
18. Customer counts are well balanced across segments (Corporate 233, Home Office 212, Consumer 210),
    indicating the customer base isn't over-concentrated in one buyer type.

## Sales Trend & Growth

19. **Year-over-year revenue grew 10.4% in 2022**, then was essentially flat in 2023 (-0.2%), before
    recovering to **+3.3% growth in 2024** — a pattern worth flagging to leadership as a possible
    plateau that 2022's growth tactics should be revisited to re-accelerate.
20. Total revenue grew from **$6.84M in 2021 to $7.79M in 2024**, a cumulative ~14% increase across
    the four-year window — steady but not explosive growth.
21. Monthly sales show clear **seasonal volatility** (visible in the Executive Summary trend line),
    which supports building inventory and staffing plans around known peak months rather than flat
    month-to-month assumptions.

## Operational / Product Mix

22. **Furniture has high revenue but moderate margin relative to its price point** — large-ticket items
    like Tables sit mid-pack on margin (23.4%), reinforcing that big-ticket categories need disciplined
    discount control even more than small-ticket ones, since absolute dollars lost per discounted unit
    are much larger.
23. The catalog shows **no structurally loss-making products** at the aggregate level — every product
    is profitable on average — which means margin problems in this business are driven by *discounting
    behavior*, not by bad product/pricing decisions.
24. **Chairs is the top sub-category in raw sales volume** within Furniture, and also holds an
    above-average 26.8% margin — a strong "hero product" candidate for featured placement.
25. The relatively even spread of sales across Region, Segment, and Category suggests this retailer has
    a **diversified, low-concentration-risk business** — the main lever for profit growth is internal
    (discount governance), not external (chasing new markets).

## Summary Takeaway for Leadership

The data tells a consistent story: **this business doesn't have a demand problem, it has a discount
discipline problem.** Revenue is healthy, diversified, and retention is strong (89.6% repeat rate), but
profit is being given away at the high end of the discount range. Tightening discount approval above
20–30% is the single highest-leverage, lowest-risk action available to improve company-wide margin
without touching pricing, marketing, or product strategy.
