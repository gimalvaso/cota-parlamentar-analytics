-- Um fornecedor por linha: os sinais de nota resumidos no fornecedor e a pontuação que
-- combina todos os sinais dele. Sozinho, cada sinal tem falso positivo; o ranking olha para
-- quem acumula sinais. Pesos e cortes em vars do dbt_project.yml; ver decisão 004.

with notas as (
    select
        documento_fornecedor,
        valor_liquido,
        compatibilidade_cnae,
        sinal_nota_repetida,
        sinal_fim_de_semana_ou_feriado
    from {{ ref('int_despesas_sinais') }}
),

resumo as (
    select
        documento_fornecedor,
        bool_or(compatibilidade_cnae = 'nenhuma') as tem_cnae_incompativel,
        bool_or(compatibilidade_cnae = 'secundario') as tem_cnae_so_secundario,
        coalesce(sum(valor_liquido) filter (where sinal_nota_repetida), 0)
            / sum(valor_liquido) as parte_valor_nota_repetida,
        -- Base: só as notas em que o sinal de fim de semana é avaliável.
        coalesce(sum(valor_liquido) filter (where sinal_fim_de_semana_ou_feriado), 0)
            / nullif(sum(valor_liquido) filter (where sinal_fim_de_semana_ou_feriado is not null), 0)
            as parte_valor_fim_de_semana
    from notas
    group by 1
),

sinais as (
    select
        p.documento_fornecedor,
        p.sinal_empresa_recente,
        p.sinal_fornecedor_exclusivo,
        r.tem_cnae_incompativel as sinal_cnae_incompativel,
        r.tem_cnae_so_secundario and not r.tem_cnae_incompativel as sinal_cnae_so_secundario,
        r.parte_valor_nota_repetida,
        r.parte_valor_nota_repetida >= {{ var('sinal_fornecedor_nota_repetida_parte_minima') }}
            as sinal_nota_repetida,
        r.parte_valor_fim_de_semana,
        r.parte_valor_fim_de_semana >= {{ var('sinal_fornecedor_fim_de_semana_parte_minima') }}
            as sinal_fim_de_semana
    from {{ ref('int_fornecedores_perfil') }} as p
    inner join resumo as r using (documento_fornecedor)
),

pontuado as (
    select
        *,
        -- Sinal nulo (não avaliável) não pontua.
        coalesce(sinal_empresa_recente, false)::integer
        + coalesce(sinal_fornecedor_exclusivo, false)::integer
        + coalesce(sinal_cnae_incompativel, false)::integer
        + coalesce(sinal_nota_repetida, false)::integer
        + coalesce(sinal_fim_de_semana, false)::integer
        + case when coalesce(sinal_cnae_so_secundario, false)
            then {{ var('ranking_peso_cnae_so_secundario') }} else 0 end
            as pontuacao
    from sinais
)

select
    *,
    pontuacao >= {{ var('ranking_pontuacao_minima_em_foco') }} as em_foco
from pontuado
