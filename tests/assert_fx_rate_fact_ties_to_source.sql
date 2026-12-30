-- For each currency, the rate fact must hold the same number of rates and the same sum
-- of rates as the source. The sum has no business meaning, it only proves that no rate
-- was lost, repeated or changed.
with
    source_rates as (
        select
            to_currency_code as currency_code,
            count(*) as rate_count,
            sum(average_rate) as average_rate_sum,
            sum(end_of_day_rate) as end_of_day_rate_sum
        from {{ ref("stg_adventure_works__sales_currencyrate") }}
        group by to_currency_code
    ),
    fact_rates as (
        select
            currencies.currency_code,
            count(*) as rate_count,
            sum(rates.average_rate) as average_rate_sum,
            sum(rates.end_of_day_rate) as end_of_day_rate_sum
        from {{ ref("fct_fx_rate") }} as rates
        inner join
            {{ ref("dim_currency") }} as currencies
            on currencies.currency_key = rates.to_currency_key
        group by currencies.currency_code
    )
select
    coalesce(source_rates.currency_code, fact_rates.currency_code) as currency_code,
    source_rates.rate_count as source_count,
    fact_rates.rate_count as fact_count
from source_rates
full outer join fact_rates on fact_rates.currency_code = source_rates.currency_code
where
    source_rates.rate_count is distinct from fact_rates.rate_count
    or source_rates.average_rate_sum is distinct from fact_rates.average_rate_sum
    or source_rates.end_of_day_rate_sum is distinct from fact_rates.end_of_day_rate_sum
    