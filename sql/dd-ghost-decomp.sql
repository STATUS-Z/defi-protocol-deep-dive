/*
================================================================================
 DeFi Protocol Deep Dive — Story: 8-metric ghost trail vs sector avg
================================================================================
 Long format: axis × period (T0 / T-7 / T-30) for selected protocol + sector avg.
 Params: date_snapshot, protocols, selected_protocol, time_offset
================================================================================
*/
WITH
params AS (
    SELECT DATE(CAST('{{date_snapshot}}' AS TIMESTAMP)) AS snapshot_date,
        DATE(CAST('{{date_snapshot}}' AS TIMESTAMP)) - INTERVAL '120' DAY AS history_start,
        '{{selected_protocol}}' AS selected_protocol,
        '{{time_offset}}' AS time_offset
),
protocol_list AS (
    SELECT TRIM(p) AS protocol_name FROM unnest(split('{{protocols}}', ',')) AS t(p) WHERE TRIM(p) <> ''
),
axis_def AS (
    SELECT * FROM (VALUES
        (0,'Liquidity','liquidity'),(1,'Efficiency','efficiency'),(2,'Revenue','revenue'),(3,'Users','users'),
        (4,'Health','health'),(5,'Stickiness','stickiness'),(6,'Momentum','momentum'),(7,'Whale','whale')
    ) AS t(axis_index,annotation_label,axis_key)
),
daily AS (
    SELECT CASE dt.project WHEN 'uniswap' THEN 'Uniswap' ELSE 'Curve' END AS protocol_name,
        CAST(dt.block_time AS DATE) AS metric_date, SUM(dt.amount_usd) AS volume_usd,
        SUM(dt.amount_usd * CASE dt.project WHEN 'uniswap' THEN 0.003 ELSE 0.0004 END) AS fees_usd,
        COUNT(DISTINCT dt.tx_from) AS users, SUM(dt.amount_usd)*3 AS tvl_usd
    FROM dex.trades dt CROSS JOIN params p
    WHERE dt.blockchain='ethereum' AND dt.project IN ('uniswap','curve')
      AND dt.block_month >= DATE_TRUNC('month', p.history_start)
      AND CAST(dt.block_time AS DATE) BETWEEN p.history_start AND p.snapshot_date
      AND EXISTS (SELECT 1 FROM protocol_list pl WHERE pl.protocol_name IN ('Uniswap','Curve'))
    GROUP BY 1,2
    UNION ALL
    SELECT CASE ls.project WHEN 'aave' THEN 'Aave' ELSE 'Maker' END, CAST(ls.block_time AS DATE),
        SUM(ls.amount_usd), SUM(ls.amount_usd)*0.0005, COUNT(DISTINCT ls.depositor), SUM(ls.amount_usd)*10
    FROM lending.supply ls CROSS JOIN params p
    WHERE ls.blockchain='ethereum' AND ls.project IN ('aave','spark')
      AND ls.block_month >= DATE_TRUNC('month', p.history_start)
      AND CAST(ls.block_time AS DATE) BETWEEN p.history_start AND p.snapshot_date
      AND EXISTS (SELECT 1 FROM protocol_list pl WHERE pl.protocol_name IN ('Aave','Maker'))
    GROUP BY 1,2
    UNION ALL
    SELECT 'Lido', CAST(s.evt_block_time AS DATE), SUM(CAST(s.amount AS DOUBLE)/1e18)*3500,
        SUM(CAST(s.amount AS DOUBLE)/1e18)*3500*0.10/365, COUNT(DISTINCT s.evt_tx_from),
        SUM(CAST(s.amount AS DOUBLE)/1e18)*350000
    FROM lido_ethereum.steth_evt_submitted s CROSS JOIN params p
    WHERE EXISTS (SELECT 1 FROM protocol_list pl WHERE pl.protocol_name='Lido')
      AND CAST(s.evt_block_time AS DATE) BETWEEN p.history_start AND p.snapshot_date
    GROUP BY 1,2
),
metrics AS (
    SELECT protocol_name, metric_date,
        GREATEST(tvl_usd,1) AS liquidity,
        volume_usd/GREATEST(tvl_usd,1) AS efficiency,
        fees_usd AS revenue,
        CAST(users AS DOUBLE) AS users,
        GREATEST(0,1-tvl_usd/GREATEST(MAX(tvl_usd) OVER (PARTITION BY protocol_name ORDER BY metric_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW),1)) AS health,
        COALESCE(users*1.0/NULLIF(LAG(users,1) OVER (PARTITION BY protocol_name ORDER BY metric_date),0),0) AS stickiness,
        COALESCE((volume_usd-LAG(volume_usd,7) OVER (PARTITION BY protocol_name ORDER BY metric_date))/NULLIF(LAG(volume_usd,7) OVER (PARTITION BY protocol_name ORDER BY metric_date),0),0) AS momentum,
        LEAST(0.8,volume_usd/NULLIF(SUM(volume_usd) OVER (PARTITION BY metric_date),0)) AS whale
    FROM daily
),
long_fmt AS (
    SELECT protocol_name, metric_date, 'liquidity' AS axis_key, liquidity AS raw_value FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'efficiency', efficiency FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'revenue', revenue FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'users', users FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'health', health FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'stickiness', stickiness FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'momentum', momentum FROM metrics
    UNION ALL SELECT protocol_name, metric_date, 'whale', whale FROM metrics
),
zscore AS (
    SELECT l.protocol_name, l.metric_date, a.axis_index, a.annotation_label, a.axis_key, l.raw_value,
        GREATEST(0,LEAST(1,(GREATEST(-3,LEAST(3,COALESCE((l.raw_value-AVG(l.raw_value) OVER (PARTITION BY l.metric_date,l.axis_key))
            /NULLIF(STDDEV(l.raw_value) OVER (PARTITION BY l.metric_date,l.axis_key),0),0)))+3)/6)) AS score
    FROM long_fmt l INNER JOIN axis_def a ON l.axis_key=a.axis_key
),
period_def AS (
    SELECT 'T0' AS period_label, 0 AS day_offset
    UNION ALL SELECT 'T-7', 7
    UNION ALL SELECT 'T-30', 30 WHERE (SELECT time_offset FROM params) IN ('30d','90d')
    UNION ALL SELECT 'T-90', 90 WHERE (SELECT time_offset FROM params) = '90d'
),
trails AS (
    SELECT z.protocol_name, z.annotation_label, z.axis_index, z.score,
        pd.period_label, pd.trail_date AS metric_date
    FROM zscore z
    INNER JOIN (
        SELECT period_label, prm.snapshot_date - day_offset * INTERVAL '1' DAY AS trail_date
        FROM period_def CROSS JOIN params prm
    ) pd ON z.metric_date = pd.trail_date
),
sector AS (
    SELECT annotation_label, axis_index, period_label, metric_date,
        AVG(score) AS sector_avg_score
    FROM trails
    GROUP BY 1,2,3,4
),
focus_proto AS (
    SELECT COALESCE(
        NULLIF((SELECT selected_protocol FROM params), 'All'),
        (SELECT protocol_name FROM trails WHERE period_label='T0' ORDER BY score DESC LIMIT 1)
    ) AS protocol_name
)
SELECT
    t.annotation_label AS axis,
    t.axis_index,
    t.period_label,
    t.protocol_name,
    ROUND(t.score, 4) AS protocol_score,
    ROUND(s.sector_avg_score, 4) AS sector_avg_score,
    ROUND(t.score - s.sector_avg_score, 4) AS vs_sector
FROM trails t
INNER JOIN sector s ON t.annotation_label = s.annotation_label
    AND t.period_label = s.period_label AND t.metric_date = s.metric_date
CROSS JOIN focus_proto fp
WHERE t.protocol_name = fp.protocol_name
ORDER BY t.axis_index, t.period_label
