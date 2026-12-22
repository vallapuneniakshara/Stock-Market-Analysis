create database Stock_market;
use stock_market;
select * from dim_company;
select * from dim_exchange;
select * from dim_sector;
select * from dim_trader;
select * from dim_portfolio;
select * from dim_calander;
select * from fact_daily_price;
select * from fact_dividends;
select * from fact_splits;
select * from fact_orders;
select * from fact_trades;
select * from fact_positions_snapshot;
select * from stocks;
select * from fact_trades_pnl_kpi;

alter table dim_sector change ï»¿sector_id sector_id text;
alter table dim_company change ï»¿company_id company_id text;
alter table dim_exchange change ï»¿exchange_id exchange_id text;
alter table dim_trader change ï»¿trader_id trader_id text;
alter table dim_portfolio change ï»¿portfolio_id portfolio_id text;
alter table dim_calander change ï»¿date date text;
alter table fact_daily_price change ï»¿date date text;
alter table fact_dividends change ï»¿date date text;
alter table fact_splits change ï»¿company_id company_id text;
alter table fact_orders change ï»¿order_id order_id text;
alter table fact_trades change ï»¿trade_id trade_id text;
alter table fact_positions_snapshot change ï»¿portfolio_id portfolio_id text;
alter table stocks change ï»¿ticker ticker text;
alter table fact_trades_pnl_kpi change ï»¿portfolio_id portfolio_id text;


SELECT
    t.trade_id, c.company_name, c.ticker, s.sector_name,
    e.exchange_name, tr.trader_name, p.portfolio_name,
    k.realized_profit, dp.close, d.dividend_per_share
FROM fact_trades t
LEFT JOIN dim_company c ON t.company_id = c.company_id
LEFT JOIN dim_sector s ON c.sector_id = s.sector_id
LEFT JOIN dim_exchange e ON c.exchange_id = e.exchange_id
LEFT JOIN dim_trader tr ON t.trader_id = tr.trader_id
LEFT JOIN dim_portfolio p ON t.portfolio_id = p.portfolio_id
LEFT JOIN fact_trades_pnl_kpi k ON t.trade_id = k.sell_trade_id
LEFT JOIN fact_daily_price dp ON t.company_id = dp.company_id AND t.date = dp.date
LEFT JOIN fact_dividends d ON t.company_id = d.company_id
LIMIT 10;


# Total trade value 
select sum(quantity * price)  Total_trade_value 
from fact_trades;


# Total Realized profit
select sum(realized_profit) Total_Realized_profit
from fact_trades_pnl_kpi;


# Total Companies tracked
select count(distinct company_id) Total_companies_tracked
from dim_company;


# Avg Trading volume 
select avg(volume) avg_trading_volume 
from fact_daily_price;


# Trade win %
SELECT CONCAT(ROUND(SUM(win_flag) * 100.0 / COUNT(*), 2),'%')
AS trade_win_per
FROM fact_trades_pnl_kpi;


# Order fill rate %
SELECT CONCAT(ROUND(SUM(CASE WHEN status = 'FILLED'
THEN 1 ELSE 0 END) * 100.0 / COUNT(*),2),'%')
AS order_fill_rate
FROM fact_orders;


# Total orders
select count(order_id) Total_orders
from fact_orders;


# Portfolio Return %
SELECT CONCAT(ROUND(COALESCE(((SUM(current_value) - SUM(initial_value))
/NULLIF(SUM(initial_value), 0)) * 100,0),2),'%')
AS PORTFOLIO_RETURN_percentage
FROM stocks;


# Portfolio Value
select sum(current_value) Portfolio_Value 
from stocks;


# Top Performing Sector Name
WITH daily_ret AS (SELECT company_id,date,close,
LAG(close) OVER (PARTITION BY company_id ORDER BY date) AS prev_close
FROM fact_daily_price)
SELECT sec.sector_name
FROM daily_ret d
JOIN dim_company c
  ON d.company_id = c.company_id
JOIN dim_sector sec
  ON c.sector_id = sec.sector_id
WHERE d.prev_close IS NOT NULL
GROUP BY sec.sector_name
ORDER BY AVG((d.close - d.prev_close) / d.prev_close) DESC
LIMIT 1;


# Dividend Yield %
WITH company_yield AS (
SELECT dv.company_id,
SUM(dv.dividend_per_share) / NULLIF(MAX(p.close), 0) * 100 AS yield_pct
FROM fact_dividends dv JOIN fact_daily_price p
ON dv.company_id = p.company_id
AND dv.date = p.date
GROUP BY dv.company_id)
SELECT CONCAT(ROUND(AVG(yield_pct), 1), '%') AS avg_dividend_yield
FROM company_yield;


#Total Market Capitalization
select sum(market_cap) Total_Market_Capitalization
from stocks;