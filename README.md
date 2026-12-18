Customer Repeat Purchase & Retention Analytics
A SQL and Power BI case study for an online grocery delivery business (Blinkit-inspired)
Project Overview
This project analyzes customer purchasing behavior for an online grocery delivery business using PostgreSQL 18 and Microsoft Power BI Desktop. The objective is to understand how often customers return after their first purchase, how much revenue repeat customers contribute, and which customers may need retention or re-engagement campaigns.

The analysis converts transaction-level data into customer-level metrics and actionable segments. It covers purchase frequency, repeat-purchase timing, revenue contribution, customer lifecycle, retention risk, and campaign prioritization.
Note: Blinkit is used as the business context for this portfolio case study. The findings below describe the project dataset and should not be interpreted as official Blinkit company results.

Business Problem
The business has multiple years of customer and transaction records but does not have a systematic view of one-time buyers, repeat buyers, or customers whose purchasing activity has declined.

The project addresses questions such as:
- How many customers purchase once versus more than once?
- What percentage of customers make a repeat purchase?
- Which purchase-frequency segments contribute the most revenue?
- How long does it take customers to make a second purchase?
- What is the typical gap between consecutive purchases?
- Which previously active customers may be at risk of becoming inactive?
- How do repeat-purchase patterns vary by region, signup channel, and product category?
- Which customer groups should receive loyalty, second-purchase, or win-back campaigns?
- What customer-level information could support CRM and marketing workflows?
Tools & Technologies
- PostgreSQL 18 — data querying, aggregation, customer segmentation, window functions, and analytical calculations.
- Microsoft Power BI Desktop — data modeling, DAX calculations, KPI cards, interactive visuals, and dashboard reporting.
- ChatGPT and Claude — used as supporting tools during project development and learning.
Dataset & Data Model
The project uses a five-table model with one fact table and four dimension tables.
Table	Model role	Rows	Purpose
order_details	Fact	7,818	Transaction and order-line information
customer_details	Dimension	760	Customer profile, signup, and status
product_details	Dimension	73	Product and category information
location_details	Dimension	24	City, state, and region information
date_details / date_table	Dimension	1,402	Calendar attributes for time analysis
Key data-modeling decisions
- sales_id uniquely identifies each sales record in the fact table.
- order_id identifies a purchase. A customer may have multiple product rows in one order, so purchases are counted using distinct order IDs, not sales rows.
- Foreign keys connect orders to customer, product, location, and date dimensions.
- Only records with order_status = 'Completed' are included when measuring successful purchases.
- Indexes are created on customer, order date, and order status fields to support common filtering and analysis.
Analysis Performed
The SQL analysis is organized around the following business questions:
1. One-time buyers, repeat buyers, and repeat-purchase rate.
2. Revenue contribution by purchase-frequency segment.
3. Customers who have not yet made a second purchase.
4. Average time between purchases by customer segment.
5. Average number of purchases per customer.
6. Days taken to make the second purchase.
7. Revenue comparison between repeat and one-time customers.
8. Previously frequent customers who have stopped purchasing.
9. Repeat-purchase differences by region, signup channel, and product category.
10. New customers with higher potential for a repeat purchase, using rule-based indicators.
11. Repeat-purchase rate trends by first-purchase cohort.
12. Customer lifecycle segmentation and recommended retention actions.
13. A consolidated customer-level output suitable for CRM or marketing workflows.
SQL concepts used
SELECT, filtering with WHERE, GROUP BY, HAVING, aggregate functions, CASE, subqueries, joins, common table expressions (CTEs), UNION ALL, window functions (ROW_NUMBER, LAG), date calculations, FILTER, PERCENTILE_CONT, NULLIF, COALESCE, and indexes.
Power BI Dashboard
The Power BI report contains four pages:
1. Purchase Frequency and Revenue — buyer types, purchase frequency, revenue contribution, and customer value.
2. Repeat Purchase Behavior and Trend — first-to-second purchase timing, purchase gaps, and cohort trends.
3. Customer Retention and Risk — one-time customers awaiting a second order, at-risk customers, inactive customers, and revenue at risk.
4. Campaign and CRM Action — lifecycle segments, customer priority, and recommended marketing actions.
DAX work
The Power BI model includes a calculated customer_orders table at customer-and-order grain, calculated columns for order sequence and previous purchase date, purchase-gap and customer-lifecycle attributes, and measures for dashboard KPIs. These calculations support customer-level reporting and interactive segmentation.
Key Findings
The following results are based on the project dataset:
- 698 buyers were identified, of whom 401 (57.45%) were repeat customers.
- Repeat customers contributed approximately 82% of revenue — about ₹1.50 crore of ₹1.83 crore.
- Average revenue per repeat customer was approximately ₹37,317, compared with ₹11,180 for a one-time customer. A repeat customer generated about 3.34 times the revenue per customer.
- 297 customers (42.55%) purchased only once.
- 183 frequent customers (five or more orders) represented about 26% of buyers and contributed approximately 55.6% of revenue.
- The median time to a second purchase was 41 days, while the average was 74.9 days, indicating that some customers take considerably longer to return.
- Among customers who repeated, approximately 38.9% returned within 30 days, around 60% within 60 days, and 71% within 90 days.
- The East region had the highest reported repeat rate (65.52%) and the South had the lowest (56.47%).
Recommendations
- Launch a second-purchase campaign for one-time buyers, using the first-order category to make the offer more relevant.
- Test an initial reminder around 21–30 days after the first purchase, ahead of the 41-day median return time, and evaluate a follow-up around day 45.
- Encourage occasional customers to progress toward frequent-customer status with milestone rewards, such as a benefit on the fifth order.
- Prioritize high-value at-risk and inactive customers for personalized win-back campaigns rather than relying only on broad promotions.
- Provide loyalty benefits to frequent customers because they contribute a substantial share of revenue.
- Investigate regional differences, particularly the lower repeat rate in the South.
- Use longer inactivity windows for categories with naturally infrequent purchase cycles, such as electronics and appliances.
- Measure campaign impact with a holdout group that does not receive the offer.
Repository Structure
A suggested structure for publishing the project:
Customer-Repeat-Purchase-Analysis/
├── README.md
├── data/
│   ├── order_details.csv
│   ├── customer_details.csv
│   ├── product_details.csv
│   ├── location_details.csv
│   └── date_details.csv
├── sql/
│   ├── table_creation.sql
│   ├── indexes.sql
│   └── customer_repeat_purchase_analysis.sql
├── powerbi/
│   └── customer_repeat_purchase_dashboard.pbix
How to Use
1. Create the five tables in PostgreSQL, creating dimension tables before the fact table so the foreign-key references can be applied.
2. Load the corresponding dataset into the tables.
3. Create the indexes used by the analysis.
4. Run the SQL queries to generate customer-level metrics, purchase intervals, revenue comparisons, and lifecycle segments.
5. Open the Power BI file in Power BI Desktop and refresh the data connections.
6. Review the four dashboard pages to explore purchase behavior, retention risk, and recommended campaign actions.
Conclusion
This project demonstrates how SQL and Power BI can be used together to turn order-level data into customer retention insights. It identifies one-time and repeat buyers, measures how quickly customers return, highlights the revenue value of repeat customers, and provides customer segments that can guide loyalty and re-engagement strategies.

The central business takeaway from this dataset is that repeat customers contribute a disproportionately large share of revenue. Improving the second-purchase journey and protecting valuable existing customers are therefore important opportunities for the business.
Author
Ishwarya R B
Aspiring Data Analyst
Skills: SQL | PostgreSQL | Power BI | DAX | Data Analysis
