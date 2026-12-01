-- O total do painel tem que ser o mesmo do arquivo oficial: OBT de despesas e soma dos
-- fornecedores iguais ao staging, ao centavo. Diferença aqui não aparece em nenhum outro lugar.
{{ config(severity='error') }}

with totais as (
    select
        (select sum(valor_liquido) from {{ ref('stg_camara__despesas') }}) as staging,
        (select sum(valor_liquido) from {{ ref('mart_despesas') }}) as despesas,
        (select sum(valor_total) from {{ ref('mart_fornecedores') }}) as fornecedores
)

select *
from totais
where despesas <> staging or fornecedores <> staging
