# RFM Customer Segmentation & Pre-Campaign ROI Analysis
### SQL + Power BI

---

## 1. Business Problem

This project answers two core marketing questions:

1. **Which customer segments can provide the highest ROI on retention campaigns?**
2. **How should the marketing team allocate its retention budget across segments?**

---

## 2. Dataset

This analysis uses two years of online retail transaction data (`retail_09_10` and `retail_10_11`), originally stored as two separate sheets.

Both tables were imported into PostgreSQL and combined into a single dataset using `UNION ALL`.

---

## 3. Tools Used

- **PostgreSQL (SQL):** Data union, deduplication, type casting, cleaning, and RFM segmentation view creation.
- **Power BI:** Data modeling, DAX measures, interactive What-If parameters, and multi-page dashboarding.

---

## 4. Project Flow Structure

```text
Raw Data (retail_09_10 + retail_10_11)
        ↓
Import into PostgreSQL (customer_analysis schema as TEXT)
        ↓
Combine Tables using UNION ALL (retail_combined)
        ↓
Data Cleaning (retail_cleaning)
  • Remove exact duplicates (RANK() OVER PARTITION BY)
  • Cast proper data types (INTEGER, TIMESTAMP, NUMERIC, VARCHAR)
  • Drop NULL customer_id & cancelled invoices ('C%')
  • Trim extra whitespace & add revenue column (quantity × price)
        ↓
RFM Segmentation View (customer_analysis.rfm_analysis)
  • Calculate Recency, Frequency & Monetary using CTEs
  • Score each metric 1–5 using NTILE(5)
  • Classify into 6 Customer Segments & 3 Value Tiers
        ↓
Power BI Data Modeling & DAX Measures
  • Build interactive What-If Simulator (Cost, Margin %, Retention %)
        ↓
3-Page Interactive Dashboard
  • Page 1: Executive Overview (Customers, Orders, Revenue, AOV, Segment Mix)
  • Page 2: ROI & Break-Even Simulator (Expected ROI %, Cost vs Net Profit, Break-Even %)
  • Page 3: Strategic Recommendations (Action Plan & Budget Allocation)
        ↓
Business Insights & Marketing Budget Reallocation
```

---

## 5. Key Findings
### Which Segments Can Give the Highest ROI?

Under the baseline scenario (**₹30 cost per customer | 30% gross margin | 10% expected retention**):

- **Overall Performance:** ₹17.37M total revenue | **₹3.44L net profit** | **195.44% baseline ROI**
- **Profit Drag:** Spending a flat ₹30 per customer on **New, Hibernating, and Lost** segments pulls down overall net profit.

  > **Note:** The baseline scenario values (₹30 cost, 30% margin, 10% retention) are sample assumptions. These parameters can be dynamically adjusted in the Power BI What-If simulator based on a company's actual assumptions and current business metrics.

### Segment-Wise ROI Breakdown

| Segment | ROI (%) | Status | Key Note |
|:---|:---:|:---:|:---|
| **Champions** | **803.47%** | Positive | Drives ~92% of total net profit (~₹3.17L) |
| **At Risk** | **108.17%** | Positive | Profitable; high upgrade potential |
| **Loyal Customers** | **107.76%** | Positive | Profitable; strong base for upselling |
| **New** | **-58.90%** | Negative | Unprofitable at flat ₹30 campaign cost |
| **Hibernating** | **-64.62%** | Negative | Unprofitable at flat ₹30 campaign cost |
| **Lost** | **-64.63%** | Negative | Unprofitable at flat ₹30 campaign cost |

---

## 6. Recommendations
### How Should the Marketing Team Allocate the Budget?

| Target Segments | Recommended Budget | Action Strategy |
|:---|:---:|:---|
| **At Risk & Loyal Customers** | **55% – 65%** | Direct the largest share here. Both segments are already profitable (over 107% ROI) and have strong potential to move up into the **Champions** segment. |
| **Champions** | **20% – 30%** | Despite generating the highest ROI and profit, they already buy frequently and spend big. Keep them on lighter, low-cost maintenance campaigns instead of over-investing. |
| **New, Hibernating & Lost** | **0% – 10%** | Pause or minimize paid spend here. Focus on free or low-cost channels (email or app reminders) first, and test any spend changes in the What-If simulator before rolling them out. |

---

## Author

**Rakshit Kumar**
