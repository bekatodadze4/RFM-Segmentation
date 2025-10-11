--Calculate intervals between applications for each client

WITH Client_Intervals AS (
  SELECT 
    client_id,
    DATEDIFF(
      MONTH,
      application_date,
      LEAD(application_date) OVER (
        PARTITION BY client_id
        ORDER BY application_date
      )
    ) AS Interval
  FROM Applications
),

Client_Avg_Interval AS (
  SELECT
    client_id,
	AVG(Interval) AS Avg_interval
  FROM Client_Intervals
  GROUP BY client_id
),

-- Calculate total monetary value of applications per client

Client_Monetary AS (
  SELECT 
    client_id,
    SUM(application_amount) AS Monetary
  FROM Applications
  GROUP BY client_id
),

--Calculate months since last application date for each client

Client_Recency AS (
  SELECT 
    client_id AS Client,
    DATEDIFF(MONTH, MAX(application_date), GETDATE()) AS Recency
  FROM Applications
  GROUP BY client_id
)

--Classify clients into segments by RFM scores

SELECT DISTINCT *,
  CASE 
    WHEN Recency_score + Frequency_score + Monetary_score <= 5 THEN 'Best'
    WHEN Recency_score + Frequency_score + Monetary_score IN (6, 7) THEN 'Promising'
    ELSE 'At Risk'
  END AS Status
FROM (

  SELECT 
    a.Client,
    a.Recency,
    b.Avg_interval AS Frequency,
    d.Monetary,

	-- Assign recency score based on months since last application

    CASE 
      WHEN a.Recency <= 6 THEN 1
      WHEN a.Recency BETWEEN 7 AND 12 THEN 2
      ELSE 3
    END AS Recency_score,

	-- Assign frequency score based on average interval between applications

    CASE 
      WHEN COALESCE(b.Avg_Interval, 6) < 3 THEN 1
      WHEN COALESCE(b.Avg_Interval, 6) BETWEEN 3 AND 5 THEN 2
      ELSE 3
    END AS Frequency_score,

	-- Assign monetary score based on total application amount

    CASE 
      WHEN d.Monetary > 350000 THEN 1
      WHEN d.Monetary BETWEEN 200000 AND 350000 THEN 2
      ELSE 3
    END AS Monetary_score

  FROM Client_Recency a
  LEFT JOIN Client_Avg_Interval b ON a.Client = b.client_id
  LEFT JOIN Client_Monetary d ON a.Client = d.client_id
) RFM_Scores
