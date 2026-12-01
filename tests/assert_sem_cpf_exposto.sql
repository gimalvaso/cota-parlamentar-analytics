-- O painel é público: nenhuma coluna de texto que vai para ele pode trazer um CPF inteiro.
-- Razão social e nome de MEI antigo trazem o CPF do dono no próprio nome (macro mascarar_cpf).
{{ config(severity='error') }}

{% set cpf = "'(^|[^0-9])[0-9]{3}\\.?[0-9]{3}\\.?[0-9]{3}-?[0-9]{2}([^0-9]|$)'" %}

with textos as (
    select 'mart_fornecedores' as modelo, fornecedor_id as id, nome_fornecedor as texto from {{ ref('mart_fornecedores') }}
    union all
    select 'mart_fornecedores', fornecedor_id, razao_social from {{ ref('mart_fornecedores') }}
    union all
    select 'mart_fornecedores', fornecedor_id, documento_exibicao from {{ ref('mart_fornecedores') }}
    union all
    select 'mart_despesas', despesa_id, nome_fornecedor from {{ ref('mart_despesas') }}
)

select *
from textos
where regexp_matches(texto, {{ cpf }})
