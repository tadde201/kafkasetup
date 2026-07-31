# Databricks notebook source
# Load the Spark DataFrame
df = spark.table("workspace.default.gold_transactions_weekly_trends")

# Convert to Pandas DataFrame
pdf = df.toPandas()

# Create a simple dashboard using pandas and matplotlib
import matplotlib.pyplot as plt

# Weekly Transactions Trend
plt.figure(figsize=(10, 6))
plt.bar(pdf['week_start_date'], pdf['weekly_transactions'])
plt.title('Weekly Transactions Trend')
plt.xlabel('Week Start Date')
plt.ylabel('Weekly Transactions')
plt.xticks(rotation=45)
plt.tight_layout()
plt.show()

# Weekly Revenue by Category
pivot = pdf.pivot_table(index='week_start_date', columns='category', values='weekly_revenue', aggfunc='sum')
pivot.plot(kind='bar', figsize=(12, 7))
plt.title('Weekly Revenue by Category')
plt.xlabel('Week Start Date')
plt.ylabel('Weekly Revenue')
plt.xticks(rotation=45)
plt.tight_layout()
plt.show()

# Average Transaction Value Trend
plt.figure(figsize=(10, 6))
plt.bar(pdf['week_start_date'], pdf['avg_transaction_value'], color='green')
plt.title('Average Transaction Value Trend')
plt.xlabel('Week Start Date')
plt.ylabel('Avg Transaction Value')
plt.xticks(rotation=45)
plt.tight_layout()
plt.show()