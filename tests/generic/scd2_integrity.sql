{% test scd2_integrity(model, column_name, valid_from, valid_to) %}

    {#
        Checks the history of a type 2 dimension (one row per version).

        Rule 1, continuity: each version must start the day after the previous
        one ends. Rule 2: each natural key must have exactly one open version
        (valid_to = 9999-12-31). The test returns the offending rows, so zero
        rows returned means the test passed.

        Example with 4 products:

            product  valid_from  valid_to    next version starts
            771      2011-05-31  2012-12-31  2013-01-01  ok: 12-31 + 1 day = 01-01
            772      2011-05-31  2013-01-15  2013-01-01  overlap: expected 01-16
            773      2011-05-31  2012-12-31  2013-02-01  gap: expected 01-01
            774      2011-05-31  2012-12-31  (none)      no open version

        Why it matters: with an overlap, one order finds two versions and the
        sales line is duplicated. With a gap or no open version, the order
        finds no version and the cost (and the margin) is missing.

        Result for the example: 772 and 773 fail rule 1, 774 fails rule 2.
        Product 771 is correct and is not returned.

        Rows with a null natural key (unknown and not applicable members) are
        ignored on purpose, because they are not real products.
    #}
    
    with
        versions as (
            select
                {{ column_name }} as natural_key,
                {{ valid_from }} as version_start,
                {{ valid_to }} as version_end,
                lead({{ valid_from }}) over (
                    partition by {{ column_name }} order by {{ valid_from }}
                ) as next_version_start
            from {{ model }}
            where {{ column_name }} is not null
        ),

        broken_continuity as (
            select
                natural_key,
                version_start,
                version_end,
                next_version_start,
                'overlap_or_gap' as issue
            from versions
            where
                next_version_start is not null
                and next_version_start <> {{ dbt.dateadd("day", 1, "version_end") }}
        ),

        wrong_open_count as (
            select
                natural_key,
                cast(null as date) as version_start,
                cast(null as date) as version_end,
                cast(null as date) as next_version_start,
                'open_versions_not_one' as issue
            from versions
            group by natural_key
            having count_if(version_end = cast('9999-12-31' as date)) <> 1
        )

    select *
    from broken_continuity
    union all
    select *
    from wrong_open_count

{% endtest %}
