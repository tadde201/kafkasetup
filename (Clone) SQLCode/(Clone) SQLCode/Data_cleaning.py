# Databricks notebook source
# Read any of your tables
df_bronze = spark.read.table("workspace.default.bronze_transactions_stacked")
df_silver = spark.read.table("workspace.default.silver_transactions_unified")
df_gold_daily = spark.read.table("workspace.default.gold_transactions_daily_summary")
df_gold_weekly = spark.read.table("workspace.default.gold_transactions_weekly_trends")

# Display the data
df_gold_daily.display()

# Or get stats
df_gold_daily.describe().display()