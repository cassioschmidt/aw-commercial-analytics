-- depends_on: {{ ref("dim_customer") }}
-- depends_on: {{ ref("dim_salesperson") }}
-- No column classified as personal or payment data may reach the marts unmasked. The
-- test reads the real columns of every marts table and fails when a column has the name
-- of a sensitive column of another layer, or is classified as sensitive in the marts
-- without a masking method in its meta. Compensation is out of scope here: it stays in
-- the marts because Sigma hides it from users outside HR.
{% set found = [] %}
{% if execute %}
    {% set sensitive_names = [] %}
    {% set marts = [] %}
    {% for node in graph.nodes.values() if node.resource_type == "model" %}
        {% if node.package_name == project_name and node.fqn[1] == "marts" %}
            {% do marts.append(node) %}
        {% endif %}
        {% for column in node.columns.values() %}
            {% set meta = column.get("config", {}).get("meta") or column.meta %}
            {% if meta.get("sensitivity") in ["pii", "payment"] and not meta.get(
                "masking"
            ) %}
                {% do sensitive_names.append(column.name | lower) %}
            {% endif %}
        {% endfor %}
    {% endfor %}
    {% for node in marts %}
        {% set relation = api.Relation.create(
            database=node.database, schema=node.schema, identifier=node.alias
        ) %}
        {% for column in adapter.get_columns_in_relation(relation) %}
            {% if column.name | lower in sensitive_names %}
                {% do found.append([node.name, column.name | lower]) %}
            {% endif %}
        {% endfor %}
    {% endfor %}
{% endif %}
{% for model_name, column_name in found %}
    select '{{ model_name }}' as model_name, '{{ column_name }}' as column_name
    union all
{% endfor %}
select cast(null as varchar) as model_name, cast(null as varchar) as column_name
where false
