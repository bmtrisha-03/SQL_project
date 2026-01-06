create database credit_card;
use credit_card;

select * from credit_card_transaction;

-- 10/29/2014
-- 2014/10/29
desc credit_card_transaction;

set sql_safe_updates=0;

UPDATE credit_card_transaction 
SET card_Date = CASE 
        WHEN card_Date REGEXP '^[0-9]{1,2}/[0-9]{1,2}/[0-9]{4}$'
        THEN DATE_FORMAT(STR_TO_DATE(card_date, '%m/%d/%Y'),'%Y-%m-%d')
    END;
desc credit_card_transaction;

ALTER TABLE credit_card_transaction
MODIFY card_date date;

alter table credit_card_transaction
modify city varchar(50),
modify card_type varchar(20),
modify exp_type varchar(20),
modify gender varchar(10);

select count(*) from credit_card_transaction;

-- 1.write a query to print top 5 cities highest spent and percenatage of contribution of total credit card spends
WITH total as 
(SELECT 
    city, SUM(amount) AS city_total_spent
FROM
    credit_card_transaction
GROUP BY city
ORDER BY city_total_spent DESC
)
,total_city as 
(SELECT 
    SUM(amount) AS spent_total
FROM
    credit_card_transaction
)
SELECT 
    t.city,
    t.city_total_spent,
    ROUND((t.city_total_spent / tc.spent_total), 5) * 100 AS total_perc_city   -- round gives digits after decimal point
FROM
    total t
        JOIN
    total_city tc -- ON 1 = 1
LIMIT 5;

 -- or --
SELECT 
    cc.city,
    SUM(amount) AS total_spent,
    ROUND(SUM(cc.amount) / (SELECT SUM(ct.amount) FROM credit_card_transaction ct) * 100, 2) AS city_total
FROM
    credit_card_transaction cc
GROUP BY 1
ORDER BY city_total DESC , cc.city ASC
LIMIT 5;

/* 2.write a query to print highest spend month and amount spend in that month for each card type.*/

WITH date_wise AS
(SELECT 
    card_type,
    MONTHNAME(card_date) AS month,  -- , date_format(card_date, '%M'),
    YEAR(card_date) AS year,  -- date_format(card_date, '%Y')
    SUM(amount) AS total_spend
	, dense_rank()OVER(PARTITION BY  card_type ORDER BY SUM(amount) DESC) AS highest_rank
FROM
    credit_card_transaction  
GROUP BY 1 , month , year -- ,  date_format(card_date, '%M')
) 
SELECT 
    card_type, month, year, total_spend
FROM
    date_wise
WHERE
    highest_rank = 1;
    
/* 3.write a query to print transaction details(all column from table) for each card type when its reaches a
cumulative of 100000 total spends.*/

WITH cumulative AS (
SELECT *,
      SUM(amount) OVER(PARTITION BY card_type ORDER BY card_date,amount ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative
FROM credit_card_transaction
) , cte2 as( select *,
dense_rank()over(partition by card_type order by cumulative) as rn_cmt
 from cumulative where cumulative>=100000
 )
 select 
  city, card_date, card_type, cumulative
 from cte2 where rn_cmt=1
 ;
 
 /* 4.write a query to find the city which had lowest percenate spend for gold card type.*/

WITH  gold_spend_city  AS
(SELECT 
    city, SUM(amount)AS gold_spend FROM credit_card_transaction
WHERE card_type = 'gold'
GROUP BY city
ORDER BY gold_spend
)
,total_spend AS 
(SELECT 
    city, SUM(amount) AS spend_city
FROM
    credit_card_transaction
GROUP BY city)
SELECT 
    gc.city,
    gc.gold_spend,
    ROUND((gold_spend / spend_city) * 100, 2) AS perc
FROM
    gold_spend_city gc
        INNER JOIN
    total_spend ts ON gc.city = ts.city
GROUP BY 1
ORDER BY perc
LIMIT 3;



SELECT 
    city,sum(amount) city_total,
    sum(case when card_type  = 'gold'  then amount else 0 end) as gold_spend,
    sum(case when card_type  = 'gold'  then amount else 0 end)/ sum(amount)
     -- sum(case when card_type  = 'silver'  then amount else 0 end) as sliver_spend,
     -- sum(case when card_type  = 'platinum'  then amount else 0 end) as platinum_spend,
     -- sum(case when card_type  = 'signature'  then amount else 0 end) as signature
    -- ROUND(SUM(CASE WHEN card_type = 'gold' THEN amount ELSE 0 END) * 100 / SUM(amount), 2) AS city_total
FROM
    credit_card_transaction
GROUP BY city
 HAVING city_total > 0
ORDER BY city_total
;

SELECT 
    ct.city,
    SUM(ct.amount),
    SUM(ct.amount) / SUM(cc.amount) * 100 AS total_trans
FROM
    credit_card_transaction ct
        INNER JOIN
    credit_card_transaction cc -- ON ct.city = cc.city
WHERE
    ct.card_type = 'gold'
GROUP BY 1
ORDER BY total_trans
;
with cte as(
SELECT 
    city,
    card_type,
    SUM(amount) AS total,
    SUM(CASE WHEN card_type = 'gold' THEN amount ELSE 0 END) AS city_total
FROM
    credit_card_transaction
GROUP BY city , card_type , amount
)
SELECT 
    city, SUM(city_total) / SUM(total) AS perc_spent_gold
FROM
    cte
GROUP BY 1
HAVING perc_spent_gold > 0
ORDER BY perc_spent_gold
;
       
--  and  for platinum
with platinum_spend_city as 
(SELECT 
    city, SUM(amount) AS spend
FROM
    credit_card_transaction
WHERE
    card_type = 'platinum'
GROUP BY city)
,total_spend as 
(SELECT 
    city, SUM(amount) AS spend_city
FROM
    credit_card_transaction
GROUP BY city)
SELECT 
    pc.city,
    pc.spend,
    ROUND((spend / spend_city) * 100, 2) AS perc
FROM
    platinum_spend_city pc
        JOIN
    total_spend ts ON pc.city = ts.city
ORDER BY perc
LIMIT 3;

-- 5.write a query to percentage contribution by female each exp_type,
SELECT 
    exp_type,SUM(CASE WHEN gender = 'f' THEN amount else 0 END) as female,SUM(amount) total_spend,
    ROUND(SUM(CASE WHEN gender = 'f' THEN amount else 0 END) * 100.0 / SUM(amount),2) AS percentage_contribution
FROM
    credit_card_transaction
GROUP BY 1;

# or

WITH female_spents AS 
(SELECT exp_type, SUM(amount) AS female_spent
FROM credit_card_transaction
WHERE
    gender = 'f'
GROUP BY exp_type)
,total_spends AS 
(SELECT 
    exp_type, SUM(amount) AS total_spent
FROM
    credit_card_transaction
GROUP BY exp_type)
SELECT 
    fs.exp_type,
    (fs.female_spent) / total_spent*100 AS female_percantage_spent
FROM
    female_spents fs
        JOIN
    total_spends ts ON fs.exp_type = ts.exp_type
GROUP BY fs.exp_type , fs.female_spent , ts.total_spent;

-- 6.write a query to percentage contribution by male each exp_type,
SELECT 
    exp_type,SUM(CASE WHEN gender = 'm' THEN amount else 0 END) as male,SUM(amount) total_spend,
    ROUND(SUM(CASE WHEN gender = 'm' THEN amount else 0 END) * 100.0 / SUM(amount),2) AS percentage_contribution
FROM
    credit_card_transaction
GROUP BY 1;

# or

WITH male_spents AS 
(SELECT exp_type, SUM(amount) AS male_spent
FROM credit_card_transaction
WHERE
    gender = 'm'
GROUP BY exp_type)
,total_spends AS 
(SELECT 
    exp_type, SUM(amount) AS total_spent
FROM
    credit_card_transaction
GROUP BY exp_type)
SELECT 
    ms.exp_type,
    (ms.male_spent) / total_spent*100 AS male_percantage_spent
FROM
    male_spents ms
        JOIN
    total_spends ts ON ms.exp_type = ts.exp_type
GROUP BY ms.exp_type , ms.male_spent , ts.total_spent;

-- 7. avg spend of each card
select * from credit_card_transaction;

select card_type,round(avg(amount),2) as avg_spend
from credit_card_transaction
group by card_type
order by avg_spend desc;

-- 8. During weekend which city has highest total spends to no_of_transaction ratio
select city,sum(amount) as total_spends,count(*) as no_of_transaction, sum(amount)/count(*) as ratio
from credit_card_transaction 
where dayname(card_date) in ('saturday','sunday')
group by city
order by ratio desc
limit 1;

-- 9. yearly spends total amt
select year(card_date) as year, sum(amount) as total_spend
from credit_card_transaction
group by year(card_date);

-- 10. for each expense type find the yearly total amt (pivoting)
select distinct exp_type from credit_card_transaction;
-- year bill , fuel , food, travel
-- 2014 1000   22333  345   4445
select year(card_date),sum(case when exp_type='bills' then amount end )as bills,
sum(case when exp_type='food' then amount end) as food,
sum(case when exp_type='entertainment' then amount end) as entertainment,
sum(case when exp_type='grocery' then amount end) as grocery,
sum(case when exp_type='travel' then amount end) as travel,
sum(case when exp_type='fuel' then amount end) as fuel
from credit_card_transaction
group by year(card_date);


