-- Between the first and the last rate of a currency, every day must have a rate, so a
-- sale in that period always finds the rate of its own day.
select
    rates.from_currency_key,
    rates.to_currency_key,
    count(distinct dates.full_date) as days_with_rate,
    {{ dbt.datediff("min(dates.full_date)", "max(dates.full_date)", "day") }}
    + 1 as days_expected
from {{ ref("fct_fx_rate") }} as rates
inner join {{ ref("dim_date") }} as dates on dates.date_key = rates.rate_date_key
group by rates.from_currency_key, rates.to_currency_key
having
    count(distinct dates.full_date)
    <> {{ dbt.datediff("min(dates.full_date)", "max(dates.full_date)", "day") }} + 1
